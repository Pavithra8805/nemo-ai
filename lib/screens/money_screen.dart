import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/nemo_character.dart';

/// The "Money" workspace (spec §5): everything the user can manage directly —
/// expenses, income, monthly + per-category budgets and savings goals. Every
/// change here flows straight into the dashboard figures and Nemo's answers.
class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key});

  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 4, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Money', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.8)),
        bottom: TabBar(
          controller: _tabs,
          labelColor: NemoColors.ink,
          unselectedLabelColor: NemoColors.muted,
          indicatorColor: NemoColors.ink,
          indicatorWeight: 2.6,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'Expenses'),
            Tab(text: 'Income'),
            Tab(text: 'Budgets'),
            Tab(text: 'Goals'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          _ExpensesTab(),
          _IncomeTab(),
          _BudgetsTab(),
          _GoalsTab(),
        ],
      ),
    );
  }
}

const _incomeSources = ['Salary', 'Freelance', 'Business', 'Investments', 'Rental', 'Other'];

String _shortCategory(String c) {
  switch (c) {
    case ExpenseCategory.rent:
      return 'Rent';
    case ExpenseCategory.utilities:
      return 'Bills';
    case ExpenseCategory.healthcare:
      return 'Health';
    default:
      return c;
  }
}

// =========================================================================
// Expenses
// =========================================================================

class _ExpensesTab extends StatelessWidget {
  const _ExpensesTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final m = state.metrics;
    final expenses = state.transactions.where((t) => !t.isIncome).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        _HeroStat(
          label: 'Spent this month',
          value: money(m.monthlyExpenses),
          icon: Icons.arrow_upward_rounded,
          tint: NemoColors.coral.withValues(alpha: 0.28),
          sub: m.usingStatement ? 'From your transactions' : 'From your estimates',
        ),
        const SizedBox(height: 16),
        NemoButton(label: 'Add an expense', icon: Icons.add_rounded, onPressed: () => openTxnForm(context, isIncome: false)),
        const SizedBox(height: 22),
        SectionHeader('All expenses', action: '${expenses.length}'),
        const SizedBox(height: 12),
        if (expenses.isEmpty)
          EmptyState(
            title: 'No expenses yet',
            body: 'Log what you spend and Nemo will break it down by category, tuck it into your budget and flag anything unusual.',
            action: 'Add an expense',
            icon: Icons.receipt_long_rounded,
            onAction: () => openTxnForm(context, isIncome: false),
          )
        else
          for (final t in expenses)
            _TxnTile(t: t, onTap: () => openTxnForm(context, existing: t, isIncome: false)),
      ],
    );
  }
}

// =========================================================================
// Income
// =========================================================================

class _IncomeTab extends StatelessWidget {
  const _IncomeTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;
    final m = state.metrics;
    final incomes = state.transactions.where((t) => t.isIncome).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        _HeroStat(
          label: 'Monthly income',
          value: money(m.monthlyIncome),
          icon: Icons.south_west_rounded,
          tint: NemoColors.mint.withValues(alpha: 0.45),
          sub: '${p.incomeSource} · paid ${p.payFrequency.toLowerCase()}',
          onTap: () => _editMonthlyIncome(context, state),
        ),
        const SizedBox(height: 10),
        NemoGhostButton(
          label: 'Edit monthly income',
          icon: Icons.edit_outlined,
          onPressed: () => _editMonthlyIncome(context, state),
        ),
        const SizedBox(height: 16),
        NemoButton(label: 'Add income', icon: Icons.add_rounded, onPressed: () => openTxnForm(context, isIncome: true)),
        const SizedBox(height: 22),
        SectionHeader('Income entries', action: '${incomes.length}'),
        const SizedBox(height: 12),
        if (incomes.isEmpty)
          EmptyState(
            title: 'No income entries',
            body: 'Add each time money comes in — a salary, a freelance payment — and Nemo will keep your safe-to-spend accurate.',
            action: 'Add income',
            icon: Icons.account_balance_wallet_rounded,
            onAction: () => openTxnForm(context, isIncome: true),
          )
        else
          for (final t in incomes)
            _TxnTile(t: t, onTap: () => openTxnForm(context, existing: t, isIncome: true)),
      ],
    );
  }

  void _editMonthlyIncome(BuildContext context, AppState state) {
    final c = TextEditingController(text: state.profile.monthlyIncome > 0 ? state.profile.monthlyIncome.toStringAsFixed(0) : '');
    var source = state.profile.incomeSource;
    var freq = state.profile.payFrequency;
    const sources = ['Salary', 'Freelance', 'Business', 'Investments', 'Pension', 'Other'];
    const freqs = ['Monthly', 'Weekly', 'Fortnightly', 'One-off'];
    showNemoSheet(
      context,
      StatefulBuilder(
        builder: (sheetCtx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Monthly income', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 16),
                NemoTextField(
                  label: 'Amount',
                  hint: '0',
                  prefix: '₹ ',
                  controller: c,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 16),
                const Text('Primary source', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final s in sources) NemoChip(label: s, selected: source == s, onTap: () => setSheet(() => source = s)),
                ]),
                const SizedBox(height: 16),
                const Text('Pay frequency', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final f in freqs) NemoChip(label: f, selected: freq == f, onTap: () => setSheet(() => freq = f)),
                ]),
                const SizedBox(height: 20),
                NemoButton(
                  label: 'Save',
                  onPressed: () async {
                    final v = double.tryParse(c.text.replaceAll(',', '')) ?? 0;
                    await state.updateProfile((pf) {
                      pf.monthlyIncome = v;
                      pf.incomeSource = source;
                      pf.payFrequency = freq;
                    });
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    HapticFeedback.lightImpact();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// Budgets
// =========================================================================

class _BudgetsTab extends StatelessWidget {
  const _BudgetsTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;
    final m = state.metrics;
    final usingIncome = p.monthlyBudget <= 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: nemoInkCard(radius: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('Monthly budget', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 14)),
                const Spacer(),
                GestureDetector(
                  onTap: () => openMonthlyBudgetSheet(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                    child: const Row(children: [
                      Icon(Icons.edit_rounded, size: 13, color: NemoColors.mint),
                      SizedBox(width: 5),
                      Text('Edit', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              Text(money(m.budget), style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -1.4)),
              const SizedBox(height: 4),
              Text(usingIncome ? 'Using your income as the budget' : 'A custom limit you set', style: const TextStyle(color: Colors.white60, fontSize: 12.5)),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: m.budgetUsedFrac.clamp(0.0, 1.0),
                  minHeight: 9,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  color: m.budgetUsedFrac > 0.9 ? NemoColors.coral : NemoColors.mint,
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Text('${money(m.spentSoFar)} spent', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const Spacer(),
                Text(
                  m.remaining >= 0 ? '${money(m.remaining)} left' : '${money(m.remaining.abs())} over',
                  style: TextStyle(color: m.remaining >= 0 ? NemoColors.mint : NemoColors.coral, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeader('Category budgets'),
        const SizedBox(height: 8),
        const Text('Set a soft limit per category and Nemo will warn you the moment you go past it.', style: TextStyle(color: NemoColors.muted, fontSize: 12.5, height: 1.4)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: nemoCard(),
          child: Column(
            children: [
              for (final c in ExpenseCategory.spending)
                _budgetRow(context, state, c, spent: m.categorySpend[c] ?? 0, budget: p.categoryBudgets[c] ?? 0),
            ],
          ),
        ),
      ],
    );
  }

  Widget _budgetRow(BuildContext context, AppState state, String category, {required double spent, required double budget}) {
    final has = budget > 0;
    final frac = has ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final over = has && spent > budget;
    return InkWell(
      onTap: () => _editCategoryBudget(context, state, category),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(11)),
              child: Icon(categoryIcon(category), size: 18, color: NemoColors.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text(category, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
                    Text(
                      has ? '${money(spent)} / ${money(budget)}' : '${money(spent)} spent · set a limit',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: over ? NemoColors.coral : NemoColors.muted),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: has ? frac : 0,
                      minHeight: 6,
                      backgroundColor: NemoColors.surfaceAlt,
                      color: over ? NemoColors.coral : NemoColors.mintDeep,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _editCategoryBudget(BuildContext context, AppState state, String category) {
    final current = state.profile.categoryBudgets[category] ?? 0;
    final c = TextEditingController(text: current > 0 ? current.toStringAsFixed(0) : '');
    showNemoSheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
                child: Icon(categoryIcon(category), size: 19, color: NemoColors.ink),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text('$category budget', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900))),
            ]),
            const SizedBox(height: 16),
            NemoTextField(
              label: 'Monthly limit',
              hint: '0',
              prefix: '₹ ',
              controller: c,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 20),
            NemoButton(
              label: 'Save limit',
              onPressed: () async {
                final v = double.tryParse(c.text.replaceAll(',', '')) ?? 0;
                await state.setCategoryBudget(category, v);
                if (context.mounted) Navigator.pop(context);
                HapticFeedback.lightImpact();
              },
            ),
            const SizedBox(height: 10),
            NemoGhostButton(
              label: 'Remove limit',
              icon: Icons.close_rounded,
              onPressed: () async {
                await state.setCategoryBudget(category, 0);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// Goals
// =========================================================================

class _GoalsTab extends StatelessWidget {
  const _GoalsTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final goals = state.profile.savingsGoals;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        if (goals.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: nemoCard(color: NemoColors.mint.withValues(alpha: 0.32)),
            child: Row(
              children: [
                ProgressRing(
                  value: _overall(goals),
                  size: 76,
                  child: Text('${(_overall(goals) * 100).toStringAsFixed(0)}%', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total saved', style: TextStyle(color: NemoColors.inkSoft, fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(
                        money(goals.fold(0.0, (a, g) => a + g.saved)),
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.8),
                      ),
                      const SizedBox(height: 2),
                      Text('across ${goals.length} goal${goals.length == 1 ? '' : 's'}', style: const TextStyle(color: NemoColors.inkSoft, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        NemoButton(label: 'New savings goal', icon: Icons.add_rounded, onPressed: () => openGoalForm(context)),
        const SizedBox(height: 22),
        const SectionHeader('Your goals'),
        const SizedBox(height: 12),
        if (goals.isEmpty)
          const EmptyState(
            title: 'No goals yet',
            body: 'Give your savings a purpose — an emergency fund, a trip, a new laptop — and Nemo will track your progress and cheer you on.',
            icon: Icons.flag_rounded,
          )
        else
          for (final g in goals)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _goalCard(context, state, g),
            ),
      ],
    );
  }

  double _overall(List<Goal> goals) {
    final target = goals.fold(0.0, (a, g) => a + g.target);
    if (target <= 0) return 0;
    final saved = goals.fold(0.0, (a, g) => a + g.saved);
    return (saved / target).clamp(0.0, 1.0);
  }

  Widget _goalCard(BuildContext context, AppState state, Goal g) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: nemoCard(),
      child: Row(
        children: [
          ProgressRing(
            value: g.progress,
            size: 66,
            stroke: 8,
            color: g.done ? NemoColors.mintDeep : NemoColors.ink,
            child: g.done
                ? const Icon(Icons.check_rounded, size: 22, color: NemoColors.mintDeep)
                : Text('${(g.progress * 100).toStringAsFixed(0)}%', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                const SizedBox(height: 3),
                Text(
                  '${money(g.saved)} of ${money(g.target)}',
                  style: const TextStyle(color: NemoColors.muted, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  g.done ? 'Goal reached — nice work!' : '${money(g.remaining)} to go',
                  style: TextStyle(fontSize: 12, color: g.done ? NemoColors.mintDeep : NemoColors.inkSoft, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _contribute(context, state, g),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: NemoColors.ink, borderRadius: BorderRadius.circular(12)),
                        child: const Text('Add money', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => openGoalForm(context, existing: g),
                    child: Container(
                      width: 40,
                      height: 38,
                      decoration: BoxDecoration(color: NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.edit_outlined, size: 17, color: NemoColors.ink),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _contribute(BuildContext context, AppState state, Goal g) {
    final c = TextEditingController();
    showNemoSheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add to "${g.title}"', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('${money(g.remaining)} left to hit your target.', style: const TextStyle(color: NemoColors.muted, fontSize: 13)),
            const SizedBox(height: 16),
            NemoTextField(label: 'Amount', hint: '0', prefix: '₹ ', controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 20),
            NemoButton(
              label: 'Add to goal',
              onPressed: () async {
                final v = double.tryParse(c.text.replaceAll(',', '')) ?? 0;
                if (v <= 0) {
                  snack(context, 'Enter an amount');
                  return;
                }
                final wasDone = g.done;
                await state.contributeToGoal(g.id, v);
                if (!context.mounted) return;
                Navigator.pop(context);
                HapticFeedback.lightImpact();
                final updated = state.profile.savingsGoals.firstWhere((x) => x.id == g.id, orElse: () => g);
                if (!wasDone && updated.done) {
                  await _celebrateGoal(context, updated);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// Shared pieces
// =========================================================================

/// A warm, celebratory moment when the user crosses a savings goal — Nemo
/// cheers, confetti-tinted card, and a nudge toward the next goal.
Future<void> _celebrateGoal(BuildContext context, Goal g) {
  HapticFeedback.heavyImpact();
  return showDialog<void>(
    context: context,
    barrierColor: NemoColors.ink.withValues(alpha: 0.55),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF7E0), Colors.white],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [BoxShadow(color: Color(0x330F2A22), blurRadius: 40, offset: Offset(0, 20))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NemoCharacter(size: 148, mood: NemoMood.celebrate),
            const SizedBox(height: 4),
            const Text('Goal reached! 🎉', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.6)),
            const SizedBox(height: 8),
            Text(
              'You hit ${money(g.target)} for "${g.title}". That\'s real progress — I\'m proud of you.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: NemoColors.inkSoft, fontSize: 13.5, height: 1.45),
            ),
            const SizedBox(height: 20),
            NemoButton(
              label: 'Keep the momentum',
              icon: Icons.flag_rounded,
              onPressed: () {
                Navigator.pop(ctx);
                openGoalForm(context);
              },
            ),
            const SizedBox(height: 10),
            NemoGhostButton(label: 'Nice!', onPressed: () => Navigator.pop(ctx)),
          ],
        ),
      ),
    ),
  );
}


class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color tint;
  final String? sub;
  final VoidCallback? onTap;

  const _HeroStat({required this.label, required this.value, required this.icon, required this.tint, this.sub, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: nemoCard(),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tint, Color.lerp(tint, Colors.white, 0.5)!],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: NemoColors.ink),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(color: NemoColors.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.8)),
                  if (sub != null) ...[
                    const SizedBox(height: 2),
                    Text(sub!, style: const TextStyle(color: NemoColors.muted, fontSize: 11.5)),
                  ],
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.chevron_right_rounded, color: NemoColors.muted),
          ],
        ),
      ),
    );
  }
}

class _TxnTile extends StatelessWidget {
  final Txn t;
  final VoidCallback onTap;
  const _TxnTile({required this.t, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: nemoCard(radius: 16),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: categoryColor(t.category, t.description.length).withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(12),
            ),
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
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: t.isIncome ? NemoColors.mintDeep : NemoColors.ink),
          ),
        ]),
      ),
    );
  }
}

/// Add/edit a transaction (expense or income). A single sheet keeps the flow
/// light — amount, description, category, date — and edits can delete too.
Future<void> openTxnForm(BuildContext context, {Txn? existing, required bool isIncome}) async {
  final state = context.read<AppState>();
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  double amount = existing?.amount.abs() ?? 0;
  var sel = isIncome
      ? (existing?.description ?? 'Salary')
      : (existing?.category ?? ExpenseCategory.other);
  DateTime date = existing?.date ?? DateTime.now();
  final chips = isIncome ? _incomeSources : ExpenseCategory.spending;

  await showNemoSheet(
    context,
    StatefulBuilder(
      builder: (sheetCtx, setSheet) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? (isIncome ? 'Add income' : 'Add expense') : 'Edit ${isIncome ? 'income' : 'expense'}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              MoneyField(label: 'Amount', hint: '0', value: amount, onChanged: (v) => amount = v),
              const SizedBox(height: 14),
              NemoTextField(
                label: isIncome ? 'Source / note' : 'Description',
                hint: isIncome ? 'e.g. Salary' : 'e.g. Coffee with a friend',
                controller: descCtrl,
              ),
              const SizedBox(height: 16),
              Text(isIncome ? 'Source' : 'Category', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in chips)
                  NemoChip(
                    label: isIncome ? c : _shortCategory(c),
                    selected: sel == c,
                    onTap: () => setSheet(() => sel = c),
                  ),
              ]),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: sheetCtx,
                    initialDate: date,
                    firstDate: DateTime(2015),
                    lastDate: DateTime.now().add(const Duration(days: 2)),
                  );
                  if (picked != null && sheetCtx.mounted) setSheet(() => date = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: NemoColors.line)),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_rounded, size: 18, color: NemoColors.ink),
                    const SizedBox(width: 10),
                    Text(dayLabel(date), style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    const Text('Change', style: TextStyle(color: NemoColors.muted, fontWeight: FontWeight.w700, fontSize: 12)),
                  ]),
                ),
              ),
              const SizedBox(height: 20),
              NemoButton(
                label: existing == null ? 'Save' : 'Update',
                onPressed: () async {
                  if (amount <= 0) {
                    snack(sheetCtx, 'Enter an amount');
                    return;
                  }
                  final desc = descCtrl.text.trim();
                  final finalDesc = desc.isEmpty ? sel : desc;
                  final category = isIncome ? ExpenseCategory.income : sel;
                  if (existing == null) {
                    await state.addTxn(amount: amount, description: finalDesc, category: category, date: date, isIncome: isIncome);
                  } else {
                    await state.updateTxn(Txn(
                      id: existing.id,
                      date: date,
                      description: finalDesc,
                      amount: isIncome ? amount : -amount,
                      category: category,
                      reviewed: true,
                    ));
                  }
                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                  HapticFeedback.lightImpact();
                },
              ),
              if (existing != null) ...[
                const SizedBox(height: 10),
                NemoGhostButton(
                  label: 'Delete',
                  icon: Icons.delete_outline_rounded,
                  onPressed: () async {
                    await state.deleteTxn(existing.id);
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  descCtrl.dispose();
}

/// Sheet to set the overall monthly budget. Shared with the dashboard's
/// quick actions.
void openMonthlyBudgetSheet(BuildContext context) {
  final state = context.read<AppState>();
  final c = TextEditingController(text: state.profile.monthlyBudget > 0 ? state.profile.monthlyBudget.toStringAsFixed(0) : '');
  showNemoSheet(
    context,
    Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Monthly budget', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('Leave it at 0 to just use your income as the budget.', style: TextStyle(color: NemoColors.muted, fontSize: 13)),
          const SizedBox(height: 16),
          NemoTextField(
            label: 'Amount',
            hint: '0',
            prefix: '₹ ',
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 20),
          NemoButton(
            label: 'Save budget',
            onPressed: () async {
              final v = double.tryParse(c.text.replaceAll(',', '')) ?? 0;
              await state.setMonthlyBudget(v);
              if (context.mounted) Navigator.pop(context);
              HapticFeedback.lightImpact();
            },
          ),
        ],
      ),
    ),
  );
}

/// Sheet to create or edit a savings goal. Shared with the dashboard.
void openGoalForm(BuildContext context, {Goal? existing}) {
  final state = context.read<AppState>();
  final titleC = TextEditingController(text: existing?.title ?? '');
  final targetC = TextEditingController(text: existing != null && existing.target > 0 ? existing.target.toStringAsFixed(0) : '');
  showNemoSheet(
    context,
    Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(existing == null ? 'New savings goal' : 'Edit goal', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            NemoTextField(label: 'What are you saving for?', hint: 'e.g. Emergency fund', controller: titleC),
            const SizedBox(height: 14),
            NemoTextField(label: 'Target amount', hint: '0', prefix: '₹ ', controller: targetC, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 20),
            NemoButton(
              label: existing == null ? 'Create goal' : 'Save goal',
              onPressed: () async {
                final title = titleC.text.trim();
                final target = double.tryParse(targetC.text.replaceAll(',', '')) ?? 0;
                if (title.isEmpty) {
                  snack(context, 'Give your goal a name');
                  return;
                }
                if (existing == null) {
                  await state.addGoal(title, target);
                } else {
                  await state.updateGoal(Goal(id: existing.id, title: title, target: target, saved: existing.saved, createdAt: existing.createdAt));
                }
                if (context.mounted) Navigator.pop(context);
                HapticFeedback.lightImpact();
              },
            ),
            if (existing != null) ...[
              const SizedBox(height: 10),
              NemoGhostButton(
                label: 'Delete goal',
                icon: Icons.delete_outline_rounded,
                onPressed: () async {
                  await state.deleteGoal(existing.id);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
