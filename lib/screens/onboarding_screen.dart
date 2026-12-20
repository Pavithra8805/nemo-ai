import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/nemo_character.dart';
import 'statement_screen.dart';
import 'voice_onboarding.dart';

/// The guided financial onboarding — the heart of the product.
///
/// A small, friendly step-by-step flow (never one long form) that can be done
/// in **manual** or **voice** mode, jumps between sections freely, and folds in
/// an optional bank-statement upload.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;
  bool voiceMode = false;

  late final TextEditingController _name;
  late final TextEditingController _occupation;
  late final TextEditingController _additionalIncome;

  static const _steps = [
    ('About you', 'Personal information'),
    ('Your income', 'Income information'),
    ('Monthly expenses', 'Where money goes'),
    ('Savings & commitments', 'Savings and financial commitments'),
    ('Your goals', 'What you want to achieve'),
    ('Challenges', 'What feels hard right now'),
    ('Bank statement', 'Optional — upload to auto-fill'),
    ('Review', 'Check everything looks right'),
  ];

  static const ageRanges = ['18-24', '25-34', '35-44', '45-54', '55+'];
  static const employmentOptions = ['Employed', 'Self-employed', 'Freelancer', 'Student', 'Between jobs', 'Retired'];
  static const incomeSources = ['Salary', 'Business', 'Freelance', 'Investments', 'Rental', 'Other'];
  static const payFrequencies = ['Monthly', 'Bi-weekly', 'Weekly', 'Irregular'];
  static const goalOptions = [
    'Build savings',
    'Reduce unnecessary spending',
    'Manage monthly expenses',
    'Reduce debt',
    'Save for a major purchase',
    'Improve overall financial wellness',
    'Build an emergency fund',
  ];
  static const challengeOptions = [
    'Difficulty saving money',
    'Spending more than planned',
    'Not knowing how to allocate my paycheck',
    'Difficulty managing expenses',
    'Not having a clear financial plan',
  ];

  @override
  void initState() {
    super.initState();
    final p = context.read<AppState>().profile;
    _name = TextEditingController(text: p.name);
    _occupation = TextEditingController(text: p.occupation);
    _additionalIncome = TextEditingController(text: p.additionalIncome);
  }

  @override
  void dispose() {
    _name.dispose();
    _occupation.dispose();
    _additionalIncome.dispose();
    super.dispose();
  }

  List<String> get _shortTitles => _steps.map((e) => e.$1).toList();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;

    if (voiceMode) {
      return VoiceOnboarding(onDone: () {
        setState(() {
          voiceMode = false;
          step = _steps.length - 1;
        });
      }, onExit: () => setState(() => voiceMode = false));
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: back + mode toggle + counter
              Row(
                children: [
                  IconButton(
                    onPressed: () => step == 0 ? context.read<AppState>().signOut() : setState(() => step--),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const Spacer(),
                  _modeToggle(p.preferredMode == 'voice'),
                  const SizedBox(width: 10),
                  Text('${step + 1}/${_steps.length}', style: const TextStyle(fontWeight: FontWeight.w800, color: NemoColors.muted)),
                ],
              ),
              const SizedBox(height: 8),
              // Section chips (jump to a section)
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _steps.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 7),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _go(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == step ? NemoColors.ink : (i < step ? NemoColors.mint : Colors.white),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: i == step ? NemoColors.ink : NemoColors.line),
                      ),
                      child: Row(children: [
                        if (i < step) const Icon(Icons.check_rounded, size: 14, color: ink),
                        if (i < step) const SizedBox(width: 4),
                        Text(_shortTitles[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: i == step ? Colors.white : ink)),
                      ]),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: SingleChildScrollView(
                    key: ValueKey(step),
                    child: _buildStep(state),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (step > 0)
                    Expanded(
                      child: NemoGhostButton(label: 'Back', onPressed: () => setState(() => step--)),
                    ),
                  if (step > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: NemoButton(
                      label: step == _steps.length - 1 ? 'Finish setup' : 'Continue',
                      icon: step == _steps.length - 1 ? Icons.check_rounded : null,
                      onPressed: () => _next(state),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeToggle(bool voiceActive) {
    Widget seg(String label, IconData icon, bool active, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: active ? NemoColors.ink : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(children: [
              Icon(icon, size: 15, color: active ? Colors.white : NemoColors.muted),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: active ? Colors.white : NemoColors.muted)),
            ]),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        seg('Manual', Icons.edit_note_rounded, !voiceActive, () => setState(() => voiceMode = false)),
        seg('Voice', Icons.graphic_eq_rounded, voiceActive, () => setState(() => voiceMode = true)),
      ]),
    );
  }

  void _go(int i) {
    context.read<AppState>().saveProfile();
    setState(() => step = i);
  }

  void _next(AppState state) {
    if (step == _steps.length - 1) {
      state.mergeStatementIntoProfile();
      state.completeOnboarding();
      return;
    }
    state.saveProfile();
    setState(() => step++);
  }

  // ---- steps -------------------------------------------------------------

  Widget _buildStep(AppState state) {
    final p = state.profile;
    switch (step) {
      case 0:
        return _personal(state, p);
      case 1:
        return _income(state, p);
      case 2:
        return _expenses(state, p);
      case 3:
        return _savings(state, p);
      case 4:
        return _goals(state, p);
      case 5:
        return _challenges(state, p);
      case 6:
        return _statement(state);
      default:
        return _review(state, p);
    }
  }

  Widget _nemoPrompt(String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NemoAvatar(size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(color: NemoColors.mint.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(14)),
              child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      );

  Widget _stepTitle(String title, String subtitle) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 30, height: 1.05, fontWeight: FontWeight.w800, letterSpacing: -1.2)),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(color: NemoColors.muted, fontSize: 14.5)),
        ],
      );

  Widget _chips(List<String> options, String selected, ValueChanged<String> onTap, {bool wrap = true}) {
    final children = options.map((o) => NemoChip(label: o, selected: selected == o, onTap: () => onTap(o))).toList();
    return wrap ? Wrap(spacing: 9, runSpacing: 9, children: children) : Column(children: children);
  }

  Widget _personal(AppState state, FinancialProfile p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('About you', 'Nemo uses this to personalise your plan.'),
        const SizedBox(height: 20),
        _nemoPrompt('Hi! Let\'s start simple — what should I call you?'),
        const SizedBox(height: 18),
        NemoTextField(
          label: 'Full name',
          hint: 'Your name',
          controller: _name,
          icon: Icons.person_outline_rounded,
          onChanged: (v) => state.editProfile((pf) => pf.name = v),
        ),
        const SizedBox(height: 20),
        const Text('Age range', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 10),
        _chips(ageRanges, p.ageRange, (v) => state.editProfile((pf) => pf.ageRange = v)),
        const SizedBox(height: 22),
        const Text('Employment status', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 10),
        _chips(employmentOptions, p.employmentStatus, (v) => state.editProfile((pf) => pf.employmentStatus = v)),
        const SizedBox(height: 22),
        NemoTextField(
          label: 'Occupation (optional)',
          hint: 'e.g. Product Designer',
          controller: _occupation,
          icon: Icons.work_outline_rounded,
          onChanged: (v) => state.editProfile((pf) => pf.occupation = v),
        ),
      ],
    );
  }

  Widget _income(AppState state, FinancialProfile p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Your income', 'So Nemo knows what you\'re working with.'),
        const SizedBox(height: 20),
        MoneyField(
          key: const ValueKey('income'),
          label: 'Monthly income',
          hint: '50,000',
          value: p.monthlyIncome,
          onChanged: (v) => state.editProfile((pf) => pf.monthlyIncome = v),
        ),
        const SizedBox(height: 20),
        const Text('Primary income source', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 10),
        _chips(incomeSources, p.incomeSource, (v) => state.editProfile((pf) => pf.incomeSource = v)),
        const SizedBox(height: 22),
        const Text('Pay frequency', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 10),
        _chips(payFrequencies, p.payFrequency, (v) => state.editProfile((pf) => pf.payFrequency = v)),
        const SizedBox(height: 22),
        NemoTextField(
          label: 'Additional income (optional)',
          hint: 'e.g. Freelance gigs, rent',
          controller: _additionalIncome,
          icon: Icons.add_circle_outline_rounded,
          onChanged: (v) => state.editProfile((pf) => pf.additionalIncome = v),
        ),
      ],
    );
  }

  Widget _expenses(AppState state, FinancialProfile p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Monthly expenses', 'Roughly what goes out each month?'),
        const SizedBox(height: 14),
        _nemoPrompt('Estimates are fine — I\'ll refine these from your statement later.'),
        const SizedBox(height: 18),
        ...ExpenseCategory.spending.map((c) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: MoneyField(
                key: ValueKey('exp_$c'),
                label: c,
                hint: '0',
                value: p.expenses[c] ?? 0,
                onChanged: (v) => state.editProfile((pf) => pf.expenses[c] = v),
              ),
            )),
      ],
    );
  }

  Widget _savings(AppState state, FinancialProfile p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Savings & commitments', 'Your safety net and what you owe.'),
        const SizedBox(height: 20),
        MoneyField(
          key: const ValueKey('savings'),
          label: 'Current savings',
          hint: '0',
          value: p.savings,
          onChanged: (v) => state.editProfile((pf) => pf.savings = v),
        ),
        const SizedBox(height: 16),
        MoneyField(
          key: const ValueKey('debt'),
          label: 'Existing debt (total)',
          hint: '0',
          value: p.debt,
          onChanged: (v) => state.editProfile((pf) => pf.debt = v),
        ),
        const SizedBox(height: 16),
        MoneyField(
          key: const ValueKey('debtRepay'),
          label: 'Monthly debt repayment',
          hint: '0',
          value: p.monthlyDebtRepayment,
          onChanged: (v) => state.editProfile((pf) => pf.monthlyDebtRepayment = v),
        ),
        const SizedBox(height: 16),
        MoneyField(
          key: const ValueKey('commitments'),
          label: 'Other regular commitments',
          hint: '0 (e.g. insurance, school fees)',
          value: p.otherCommitments,
          onChanged: (v) => state.editProfile((pf) => pf.otherCommitments = v),
        ),
      ],
    );
  }

  Widget _goals(AppState state, FinancialProfile p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Your goals', 'Pick what matters most right now.'),
        const SizedBox(height: 14),
        _nemoPrompt('Choose as many as you like — I\'ll keep them front of mind.'),
        const SizedBox(height: 18),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: goalOptions.map((g) {
            final selected = p.goals.contains(g);
            return NemoChip(
              label: g,
              selected: selected,
              onTap: () => state.editProfile((pf) {
                selected ? pf.goals.remove(g) : pf.goals.add(g);
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        _AddCustom(
          hint: 'Add a custom goal…',
          onAdd: (v) => state.editProfile((pf) {
            if (v.isNotEmpty && !pf.goals.contains(v)) pf.goals.add(v);
          }),
        ),
        if (p.goals.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: p.goals
                  .where((g) => !goalOptions.contains(g))
                  .map((g) => Chip(
                        label: Text(g),
                        onDeleted: () => state.editProfile((pf) => pf.goals.remove(g)),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: NemoColors.line),
                      ))
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _challenges(AppState state, FinancialProfile p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('What feels hard?', 'Be honest — this shapes Nemo\'s advice.'),
        const SizedBox(height: 18),
        _chips(
          challengeOptions,
          '',
          (v) => state.editProfile((pf) {
            if (pf.challenges.contains(v)) {
              pf.challenges.remove(v);
            } else {
              pf.challenges.add(v);
            }
          }),
          wrap: true,
        ),
        const SizedBox(height: 20),
        if (p.challenges.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: nemoCard(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [
                  Icon(Icons.auto_awesome_rounded, size: 18, color: NemoColors.coral),
                  SizedBox(width: 8),
                  Text('Nemo will focus on', style: TextStyle(fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 10),
                ...p.challenges.map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(children: [
                        const Icon(Icons.check_circle_rounded, size: 16, color: NemoColors.mintDeep),
                        const SizedBox(width: 8),
                        Expanded(child: Text(c, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                      ]),
                    )),
              ],
            ),
          ),
      ],
    );
  }

  Widget _statement(AppState state) {
    final uploaded = state.statement?.ok ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Bank statement', 'Optional — I\'ll read it and fill things in.'),
        const SizedBox(height: 16),
        _nemoPrompt(
          'Upload a PDF statement and I\'ll pull out your transactions, spot income and '
          'expenses, and build a summary. No statement? No problem — skip this.',
        ),
        const SizedBox(height: 18),
        if (uploaded)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nemoCard(color: NemoColors.mint.withValues(alpha: 0.3)),
            child: Row(children: [
              const Icon(Icons.task_alt_rounded, color: NemoColors.ink, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(state.statement!.fileName, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      '${state.statement!.transactions.length} transactions found',
                      style: const TextStyle(color: NemoColors.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ]),
          )
        else
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatementScreen())),
            child: DottedUploadBox(),
          ),
        const SizedBox(height: 16),
        if (uploaded)
          NemoGhostButton(
            label: 'Review uploaded statement',
            icon: Icons.fact_check_outlined,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatementScreen())),
          ),
        if (uploaded) const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: () => _next(state),
            child: const Text('Skip for now', style: TextStyle(color: NemoColors.muted, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }

  Widget _review(AppState state, FinancialProfile p) {
    final rows = <(String, String)>[
      ('Name', p.name.isEmpty ? '—' : p.name),
      ('Age range', p.ageRange),
      ('Employment', '${p.employmentStatus}${p.occupation.isNotEmpty ? ' · ${p.occupation}' : ''}'),
      ('Monthly income', '₹${p.monthlyIncome.toStringAsFixed(0)}'),
      ('Income source', '${p.incomeSource} · ${p.payFrequency}'),
      ('Total expenses', '₹${p.totalExpenses.toStringAsFixed(0)}'),
      ('Current savings', '₹${p.savings.toStringAsFixed(0)}'),
      ('Debt', '₹${p.debt.toStringAsFixed(0)}'),
      ('Goals', p.goals.isEmpty ? '—' : p.goals.join(', ')),
      ('Challenges', p.challenges.isEmpty ? '—' : p.challenges.join(', ')),
      ('Statement', state.statement?.ok ?? false ? state.statement!.fileName : 'Not uploaded'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Review', 'Everything look right? You can jump back anytime.'),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: nemoCard(),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                GestureDetector(
                  onTap: () => _go(_rowToStep(i)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                    decoration: BoxDecoration(
                      border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: NemoColors.line)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 108, child: Text(rows[i].$1, style: const TextStyle(color: NemoColors.muted, fontSize: 12.5, fontWeight: FontWeight.w700))),
                        Expanded(child: Text(rows[i].$2, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
                        const Icon(Icons.edit_outlined, size: 15, color: NemoColors.muted),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: nemoCard(color: NemoColors.surfaceAlt),
          child: Row(children: [
            const NemoAvatar(size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                p.monthlyIncome > 0
                    ? 'Nice work! Based on this, you keep about ₹${(p.monthlyIncome - p.totalExpenses).toStringAsFixed(0)} a month.'
                    : 'Add your income on the first steps and I\'ll show your full picture.',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, height: 1.35),
              ),
            ),
          ]),
        ),
      ],
    );
  }

  int _rowToStep(int rowIndex) {
    switch (rowIndex) {
      case 0:
      case 1:
      case 2:
        return 0;
      case 3:
      case 4:
        return 1;
      case 5:
        return 2;
      case 6:
      case 7:
        return 3;
      case 8:
        return 4;
      case 9:
        return 5;
      default:
        return 6;
    }
  }
}

class _AddCustom extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onAdd;
  const _AddCustom({required this.hint, required this.onAdd});

  @override
  State<_AddCustom> createState() => _AddCustomState();
}

class _AddCustomState extends State<_AddCustom> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: NemoTextField(label: 'Anything else?', hint: widget.hint, controller: _c, icon: Icons.add_rounded),
        ),
        const SizedBox(width: 10),
        Padding(
          padding: const EdgeInsets.only(top: 22),
          child: CircleAvatar(
            radius: 26,
            backgroundColor: NemoColors.ink,
            child: IconButton(
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              onPressed: () {
                final v = _c.text.trim();
                if (v.isEmpty) return;
                widget.onAdd(v);
                _c.clear();
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Dotted-border upload box used on the statement step.
class DottedUploadBox extends StatelessWidget {
  const DottedUploadBox({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 34),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: NemoColors.line, width: 1.4),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(color: NemoColors.mint.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.upload_file_rounded, color: NemoColors.ink),
          ),
          const SizedBox(height: 14),
          const Text('Upload bank statement', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 4),
          const Text('PDF up to a few megabytes', style: TextStyle(color: NemoColors.muted, fontSize: 12.5)),
        ],
      ),
    );
  }
}
