import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../services/statement_parser.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/nemo_character.dart';
import 'onboarding_screen.dart';

/// Upload a PDF bank statement, watch it being processed, then review and
/// correct every extracted transaction before it is saved to the workspace.
class StatementScreen extends StatefulWidget {
  const StatementScreen({super.key});

  @override
  State<StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState extends State<StatementScreen> {
  StatementResult? _result;
  List<Txn> _txns = [];
  bool _processing = false;
  String _status = '';
  int _stage = 0;
  Timer? _stageTimer;

  static const _stages = [
    'Reading your PDF…',
    'Extracting transactions…',
    'Identifying income & expenses…',
    'Categorising and summarising…',
  ];

  @override
  void initState() {
    super.initState();
    final existing = context.read<AppState>().statement;
    if (existing != null) {
      _result = existing;
      _txns = [...existing.transactions];
    }
  }

  @override
  void dispose() {
    _stageTimer?.cancel();
    super.dispose();
  }

  void _startStages() {
    _stage = 0;
    _status = _stages[0];
    _stageTimer?.cancel();
    _stageTimer = Timer.periodic(const Duration(milliseconds: 650), (t) {
      if (!mounted) return;
      if (_stage < _stages.length - 1) {
        setState(() {
          _stage++;
          _status = _stages[_stage];
        });
      }
    });
  }

  Future<void> _pick() async {
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (picked.isEmpty) return;
      final f = picked.first;
      final bytes = await f.readAsBytes();
      if (bytes.isEmpty) {
        _fail('We could not read that file. Please try another PDF.');
        return;
      }
      await _process(bytes, f.name);
    } catch (e) {
      _fail('Something went wrong reading that file. Please try again.');
    }
  }

  Future<void> _process(Uint8List bytes, String name) async {
    setState(() {
      _processing = true;
      _result = null;
    });
    _startStages();
    // Yield so the progress UI paints before the (fast) parsing runs.
    await Future.delayed(const Duration(milliseconds: 1400));
    final result = StatementParser.parse(bytes, name);
    _stageTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _processing = false;
      _result = result;
      _txns = [...result.transactions];
    });
  }

  Future<void> _loadSample() async {
    setState(() {
      _processing = true;
      _result = null;
    });
    _startStages();
    await Future.delayed(const Duration(milliseconds: 1600));
    final result = StatementParser.parseText(_sampleStatement, 'sample_statement_nov.pdf');
    result.pageCount = 3;
    result.snippet = _sampleStatement.split('\n').take(7).toList();
    _stageTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _processing = false;
      _result = result;
      _txns = [...result.transactions];
    });
  }

  void _fail(String msg) {
    setState(() {
      _processing = false;
      _result = StatementResult(fileName: 'statement.pdf', error: msg);
      _txns = [];
    });
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    final merged = StatementResult(
      fileName: _result!.fileName,
      pageCount: _result!.pageCount,
      rawLineCount: _result!.rawLineCount,
      transactions: _txns,
      snippet: _result!.snippet,
    );
    await state.applyStatement(merged);
    await state.mergeStatementIntoProfile();
    if (mounted) {
      snack(context, 'Statement added to your workspace');
      Navigator.pop(context);
    }
  }

  Future<void> _editTxn(int index) async {
    final t = _txns[index];
    final desc = TextEditingController(text: t.description);
    final amt = TextEditingController(text: t.amount.abs().toStringAsFixed(0));
    var category = t.category;
    var isIncome = t.isIncome;

    showNemoSheet(
      context,
      StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Edit transaction', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 16),
              NemoTextField(label: 'Description', hint: 'Description', controller: desc),
              const SizedBox(height: 14),
              NemoTextField(
                label: 'Amount',
                hint: '0',
                controller: amt,
                prefix: '₹ ',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: NemoChip(
                    label: 'Expense',
                    icon: Icons.arrow_upward_rounded,
                    selected: !isIncome,
                    onTap: () => setLocal(() => isIncome = false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: NemoChip(
                    label: 'Income',
                    icon: Icons.arrow_downward_rounded,
                    selected: isIncome,
                    onTap: () => setLocal(() => isIncome = true),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              const Text('Category', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [...ExpenseCategory.spending, ExpenseCategory.income]
                    .map((c) => NemoChip(
                          label: c,
                          selected: category == c,
                          onTap: () => setLocal(() => category = c),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: NemoGhostButton(
                    label: 'Delete',
                    icon: Icons.delete_outline_rounded,
                    onPressed: () {
                      setState(() => _txns.removeAt(index));
                      Navigator.pop(ctx);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: NemoButton(
                    label: 'Save',
                    onPressed: () {
                      final v = double.tryParse(amt.text.replaceAll(',', '')) ?? t.amount.abs();
                      setState(() {
                        _txns[index] = Txn(
                          id: t.id,
                          date: t.date,
                          description: desc.text.trim().isEmpty ? t.description : desc.text.trim(),
                          amount: isIncome ? v.abs() : -v.abs(),
                          category: category,
                          reviewed: true,
                        );
                      });
                      Navigator.pop(ctx);
                    },
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank statement', style: TextStyle(fontWeight: FontWeight.w900)),
        leading: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
      ),
      body: SafeArea(
        child: _processing
            ? _processingView()
            : (_result == null ? _uploadView() : _resultView()),
      ),
    );
  }

  Widget _uploadView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NemoCharacter(size: 150, wave: true),
          const SizedBox(height: 8),
          const Text('Upload your statement', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -1)),
          const SizedBox(height: 8),
          const Text(
            'Nemo reads your PDF on-device, pulls out every transaction, spots income and expenses and builds a summary. You can review and fix anything before saving.',
            style: TextStyle(color: NemoColors.muted, fontSize: 14, height: 1.45),
          ),
          const SizedBox(height: 22),
          GestureDetector(onTap: _pick, child: const DottedUploadBox()),
          const SizedBox(height: 14),
          NemoGhostButton(label: 'Try a sample statement', icon: Icons.science_outlined, onPressed: _loadSample),
        ],
      ),
    );
  }

  Widget _processingView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const NemoCharacter(size: 150, speaking: true),
          const SizedBox(height: 26),
          SizedBox(
            width: 220,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.05, end: (_stage + 1) / _stages.length),
                duration: const Duration(milliseconds: 600),
                builder: (_, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 6,
                  backgroundColor: NemoColors.surfaceAlt,
                  color: NemoColors.mintDeep,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              _status,
              key: ValueKey(_status),
              style: const TextStyle(fontWeight: FontWeight.w700, color: NemoColors.ink),
            ),
          ),
          const SizedBox(height: 6),
          const Text('All processing happens on your device', style: TextStyle(color: NemoColors.muted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _resultView() {
    final r = _result!;
    if (r.error != null) return _errorView(r.error!);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _documentPreview(r),
                const SizedBox(height: 18),
                _summaryCard(),
                const SizedBox(height: 22),
                SectionHeader('Transactions', action: '${_txns.length} found'),
                const SizedBox(height: 4),
                const Text('Tap any row to review or correct it.', style: TextStyle(color: NemoColors.muted, fontSize: 12.5)),
                const SizedBox(height: 12),
                ...(_txns.asMap().entries.map((e) => _txnRow(e.key, e.value))),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: NemoColors.line)),
          ),
          child: Row(children: [
            Expanded(
              child: NemoGhostButton(label: 'Cancel', onPressed: () => Navigator.pop(context)),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: NemoButton(label: 'Use this statement', icon: Icons.check_rounded, onPressed: _txns.isEmpty ? null : _save),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _documentPreview(StatementResult r) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: nemoCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: NemoColors.coral.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.picture_as_pdf_rounded, color: NemoColors.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${r.pageCount} pages · ${r.transactions.length} transactions', style: const TextStyle(color: NemoColors.muted, fontSize: 12)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: NemoColors.mint.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(20)),
              child: const Row(children: [
                Icon(Icons.check_circle_rounded, size: 13, color: NemoColors.ink),
                SizedBox(width: 4),
                Text('Processed', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              ]),
            ),
          ]),
          if (r.snippet.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Document preview', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: NemoColors.muted, letterSpacing: 0.5)),
                  const SizedBox(height: 8),
                  ...r.snippet.map((l) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          l,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: NemoColors.inkSoft, fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                      )),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryCard() {
    final income = _txns.where((t) => t.isIncome).fold(0.0, (a, t) => a + t.amount);
    final expense = _txns.where((t) => !t.isIncome).fold(0.0, (a, t) => a + t.amount.abs());
    final catMap = <String, double>{};
    for (final t in _txns.where((t) => !t.isIncome)) {
      catMap[t.category] = (catMap[t.category] ?? 0) + t.amount.abs();
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: nemoCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Financial summary', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 14),
          Row(children: [
            DonutChart(
              data: catMap,
              size: 140,
              centerTitle: 'Spent',
              centerValue: moneyShort(expense),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: [
                  _mini('Income', money(income), NemoColors.mintDeep),
                  const SizedBox(height: 12),
                  _mini('Expenses', money(expense), NemoColors.coral),
                  const SizedBox(height: 12),
                  _mini('Net', money(income - expense), NemoColors.ink),
                ],
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _mini(String label, String value, Color color) => Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(color: NemoColors.muted, fontSize: 12.5, fontWeight: FontWeight.w600))),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
      ]);

  Widget _txnRow(int index, Txn t) {
    return GestureDetector(
      onTap: () => _editTxn(index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: nemoCard(radius: 16),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: categoryColor(t.category, index).withValues(alpha: 0.25), borderRadius: BorderRadius.circular(12)),
            child: Icon(categoryIcon(t.category), size: 19, color: NemoColors.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text('${dayLabel(t.date)} · ${t.category}', style: const TextStyle(color: NemoColors.muted, fontSize: 11.5)),
            ]),
          ),
          Text(
            money(t.amount),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 14,
              color: t.isIncome ? NemoColors.mintDeep : NemoColors.ink,
            ),
          ),
        ]),
      ),
    );
  }

  Widget _errorView(String msg) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(26),
      child: Column(
        children: [
          const SizedBox(height: 20),
          const NemoCharacter(size: 130),
          const SizedBox(height: 18),
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(color: NemoColors.coral.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(22)),
            child: const Icon(Icons.error_outline_rounded, color: NemoColors.ink, size: 34),
          ),
          const SizedBox(height: 18),
          const Text('We couldn\'t process that file', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: NemoColors.muted, height: 1.5)),
          const SizedBox(height: 24),
          NemoButton(label: 'Try another PDF', icon: Icons.upload_file_rounded, onPressed: () => setState(() => _result = null)),
          const SizedBox(height: 12),
          NemoGhostButton(label: 'Try a sample statement', onPressed: () => setState(() {
                _result = null;
                _loadSample();
              })),
        ],
      ),
    );
  }
}

const _sampleStatement = '''
HDFC BANK LIMITED — Statement of Account
Account: 50100234567890   Branch: Koramangala   Period: 01/11/2026 - 30/11/2026
Date  Narration  Ref  Debit  Credit  Balance
01/11/2026  SALARY CREDIT ACME PVT LTD  85000.00  143500.00
02/11/2026  UPI-SWIGGY  640.00  142860.00
03/11/2026  AMAZON PAY 2350.00  140510.00
04/11/2026  BESCOM ELECTRICITY BILL 1580.00  138930.00
05/11/2026  UBER INDIA 310.00  138620.00
07/11/2026  NETFLIX SUBSCRIPTION 649.00  137971.00
08/11/2026  BIGBASKET 3120.00  134851.00
09/11/2026  ZOMATO 890.00  133961.00
10/11/2026  RENT LANDLORD NEFT 22000.00  111961.00
12/11/2026  APOLLO PHARMACY 540.00  111421.00
14/11/2026  SPOTIFY INDIA 119.00  111302.00
16/11/2026  PVR CINEMAS 700.00  110602.00
18/11/2026  JIO POSTPAID RECHARGE 399.00  110203.00
20/11/2026  FLIPKART 1899.00  108304.00
22/11/2026  OLA CABS 260.00  108044.00
25/11/2026  CREDIT CARD EMI 5000.00  103044.00
28/11/2026  FREELANCE PAYOUT RECEIVED 12000.00  115044.00
''';
