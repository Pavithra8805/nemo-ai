import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models.dart';
import '../services/finance_engine.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/nemo_character.dart';
import 'money_screen.dart';
import 'notifications_screen.dart';
import 'statement_screen.dart';

/// The user's "personal financial workspace" — a calm single glance at their
/// money position, where it goes, what Nemo notices, and recent activity.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;
    final m = state.metrics;

    return SafeArea(
      child: RefreshIndicator(
        color: NemoColors.ink,
        onRefresh: () async => state.saveProfile(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            _greeting(context, state, p),
            const SizedBox(height: 18),
            if (!m.hasData)
              _emptyWorkspace(context)
            else ...[
              _nemoStrip(p, m),
              const SizedBox(height: 16),
              _safeToSpend(m),
              const SizedBox(height: 16),
              _quickActions(context),
              const SizedBox(height: 14),
              _statRow(m),
              const SizedBox(height: 14),
              _stats(p, m),
              const SizedBox(height: 14),
              _budgetCard(context, m),
              const SizedBox(height: 14),
              _goalsCard(context, p),
              const SizedBox(height: 24),
              SectionHeader('Where your money goes', action: m.usingStatement ? 'From statement' : 'Your estimate'),
              const SizedBox(height: 14),
              _spendingCard(m),
              const SizedBox(height: 24),
              SectionHeader('Nemo notices', trailingIcon: Icons.auto_awesome_rounded),
              const SizedBox(height: 12),
              _insights(context, state),
              const SizedBox(height: 24),
              const SectionHeader('Recent activity'),
              const SizedBox(height: 12),
              _recent(context, state),
            ],
          ],
        ),
      ),
    );
  }

  Widget _greeting(BuildContext context, AppState state, FinancialProfile p) {
    final name = p.name.trim().isEmpty ? 'there' : p.name.split(' ').first;
    final hour = DateTime.now().hour;
    final time = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(time, style: const TextStyle(color: NemoColors.muted, fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text('Hey $name 👋', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -1)),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: nemoCard(radius: 14),
                child: const Icon(Icons.notifications_none_rounded, color: NemoColors.ink),
              ),
              if (state.reminders.isNotEmpty)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    constraints: const BoxConstraints(minWidth: 20),
                    decoration: BoxDecoration(color: NemoColors.coral, borderRadius: BorderRadius.circular(20), border: Border.all(color: NemoColors.cream, width: 2)),
                    alignment: Alignment.center,
                    child: Text('${state.reminders.length}', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// A living moment with Nemo — the mascot's mood and message react to how the
  /// user's money is actually doing, so Nemo feels emotionally present.
  Widget _nemoStrip(FinancialProfile p, FinanceMetrics m) {
    final (mood, title, body) = _nemoMood(p, m);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 18, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [mood.aura.withValues(alpha: 0.30), Colors.white],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: NemoColors.line),
        boxShadow: nemoShadow,
      ),
      child: Row(
        children: [
          NemoCharacter(size: 96, mood: mood),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(color: mood.aura.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(20)),
                    child: const Text('Nemo', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: NemoColors.ink)),
                  ),
                  const SizedBox(width: 8),
                  Text(_moodLabel(mood), style: const TextStyle(fontSize: 11, color: NemoColors.muted, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, letterSpacing: -0.2)),
                const SizedBox(height: 3),
                Text(body, style: const TextStyle(color: NemoColors.inkSoft, fontSize: 12.5, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _safeToSpend(FinanceMetrics m) {
    final frac = m.budget > 0 ? (m.spentSoFar / m.budget).clamp(0.0, 1.0) : 0.0;
    final overspent = m.remaining < 0;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: nemoInkCard(),
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -60,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [NemoColors.mint.withValues(alpha: 0.30), Colors.transparent]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('Safe to spend', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 14)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      Icon(m.usingStatement ? Icons.verified_rounded : Icons.edit_rounded, size: 12, color: NemoColors.mint),
                      const SizedBox(width: 5),
                      Text(m.usingStatement ? 'Live data' : 'Estimated', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 10),
                Text(
                  money(m.safeToSpend),
                  style: TextStyle(color: overspent ? NemoColors.coral : Colors.white, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -1.6),
                ),
                const SizedBox(height: 4),
                Text(
                  overspent ? 'You\'re over income this month' : 'left for the next ${m.daysLeft} days · ${money(m.dailySafe)}/day',
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: frac,
                    minHeight: 9,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    color: frac > 0.9 ? NemoColors.coral : NemoColors.mint,
                  ),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Text('${money(m.spentSoFar)} spent', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const Spacer(),
                  Text('${money(m.budget)} income', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(FinanceMetrics m) {
    return Row(children: [
      Expanded(child: StatCard(label: 'Income', value: moneyShort(m.monthlyIncome), icon: Icons.arrow_downward_rounded, tint: NemoColors.mint.withValues(alpha: 0.45))),
      const SizedBox(width: 12),
      Expanded(child: StatCard(label: 'Expenses', value: moneyShort(m.monthlyExpenses), icon: Icons.arrow_upward_rounded, tint: NemoColors.coral.withValues(alpha: 0.28))),
    ]);
  }

  Widget _stats(FinancialProfile p, FinanceMetrics m) {
    return Row(children: [
      Expanded(
        child: StatCard(
          label: 'Savings rate',
          value: pct(m.savingsRate),
          icon: Icons.savings_rounded,
          tint: NemoColors.sky.withValues(alpha: 0.35),
          sub: m.savingsRate >= 20 ? 'On track' : 'Aim for 20%',
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: StatCard(
          label: 'Net this month',
          value: moneyShort(m.net),
          icon: Icons.account_balance_wallet_rounded,
          tint: NemoColors.lavender.withValues(alpha: 0.35),
          sub: m.net >= 0 ? 'Positive' : 'In the red',
        ),
      ),
    ]);
  }

  Widget _quickActions(BuildContext context) {
    final actions = [
      _Qa('Add expense', Icons.remove_circle_outline_rounded, () => openTxnForm(context, isIncome: false)),
      _Qa('Add income', Icons.add_circle_outline_rounded, () => openTxnForm(context, isIncome: true)),
      _Qa('Set budget', Icons.tune_rounded, () => openMonthlyBudgetSheet(context)),
      _Qa('New goal', Icons.flag_outlined, () => openGoalForm(context)),
    ];
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) => _quickTile(actions[i]),
      ),
    );
  }

  Widget _quickTile(_Qa a) {
    return GestureDetector(
      onTap: a.onTap,
      child: Container(
        width: 96,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: nemoCard(radius: 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: NemoColors.mint.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(11)),
              child: Icon(a.icon, size: 19, color: NemoColors.ink),
            ),
            const SizedBox(height: 6),
            Text(a.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
          ],
        ),
      ),
    );
  }

  Widget _budgetCard(BuildContext context, FinanceMetrics m) {
    final frac = m.budgetUsedFrac.clamp(0.0, 1.0);
    final over = m.remaining < 0;
    return GestureDetector(
      onTap: () => openMonthlyBudgetSheet(context),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: nemoCard(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.tune_rounded, size: 18, color: NemoColors.ink),
            const SizedBox(width: 8),
            const Text('Monthly budget', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
            const Spacer(),
            Text('${(m.budgetUsedFrac * 100).toStringAsFixed(0)}% used', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: over ? NemoColors.coral : NemoColors.ink)),
          ]),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 8,
              backgroundColor: NemoColors.surfaceAlt,
              color: over ? NemoColors.coral : NemoColors.mintDeep,
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Text('${money(m.spentSoFar)} of ${money(m.budget)}', style: const TextStyle(color: NemoColors.muted, fontSize: 12, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(
              over ? '${money(m.remaining.abs())} over' : '${money(m.remaining)} left',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: over ? NemoColors.coral : NemoColors.mintDeep),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _goalsCard(BuildContext context, FinancialProfile p) {
    final goals = p.savingsGoals;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: nemoCard(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.savings_rounded, size: 18, color: NemoColors.ink),
          const SizedBox(width: 8),
          const Text('Savings goals', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
          const Spacer(),
          GestureDetector(
            onTap: () => openGoalForm(context),
            child: const Row(children: [
              Icon(Icons.add_rounded, size: 16, color: NemoColors.muted),
              Text('Add', style: TextStyle(fontSize: 12.5, color: NemoColors.muted, fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
        if (goals.isEmpty) ...[
          const SizedBox(height: 10),
          const Text('No goals yet — give your savings a purpose and Nemo will track your progress.', style: TextStyle(color: NemoColors.muted, fontSize: 12.5, height: 1.4)),
        ] else ...[
          const SizedBox(height: 14),
          for (final g in goals.take(2)) Padding(padding: const EdgeInsets.only(bottom: 14), child: _goalMini(g)),
        ],
      ]),
    );
  }

  Widget _goalMini(Goal g) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
        Text('${money(g.saved)} / ${money(g.target)}', style: const TextStyle(color: NemoColors.muted, fontSize: 11.5, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 7),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: g.progress,
          minHeight: 7,
          backgroundColor: NemoColors.surfaceAlt,
          color: g.done ? NemoColors.mintDeep : NemoColors.ink,
        ),
      ),
    ]);
  }

  Widget _spendingCard(FinanceMetrics m) {
    if (m.categorySpend.isEmpty) {
      return const EmptyState(
        title: 'No spending yet',
        body: 'Add expenses or upload a statement and Nemo will break down exactly where your money goes.',
        icon: Icons.pie_chart_outline_rounded,
      );
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: nemoCard(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          DonutChart(data: m.categorySpend, size: 148, centerTitle: 'Spent', centerValue: moneyShort(m.monthlyExpenses)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < m.categorySpend.keys.take(5).length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _legend(
                      chartPalette[i % chartPalette.length],
                      m.categorySpend.keys.elementAt(i),
                      m.categorySpend.values.elementAt(i),
                      m.monthlyExpenses,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label, double value, double total) {
    final share = total > 0 ? value / total * 100 : 0;
    return Row(children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 8),
      Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
      Text('${share.toStringAsFixed(0)}%', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: NemoColors.ink)),
    ]);
  }

  Widget _insights(BuildContext context, AppState state) {
    final insights = state.insights;
    if (insights.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: nemoCard(color: NemoColors.mint.withValues(alpha: 0.28)),
        child: Row(children: [
          const NemoAvatar(size: 44),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'All steady. Keep logging your spending and I\'ll flag anything worth your attention.',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, height: 1.35),
            ),
          ),
        ]),
      );
    }
    return Column(
      children: [
        for (final i in insights.take(3)) ...[
          _insightTile(i),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _insightTile(Insight i) {
    final Color tint;
    final IconData icon;
    switch (i.tone) {
      case InsightTone.good:
        tint = NemoColors.mint.withValues(alpha: 0.35);
        icon = Icons.trending_up_rounded;
        break;
      case InsightTone.warn:
        tint = NemoColors.coral.withValues(alpha: 0.28);
        icon = Icons.warning_amber_rounded;
        break;
      default:
        tint = NemoColors.surfaceAlt;
        icon = Icons.auto_awesome_rounded;
    }
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: nemoCard(color: tint),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 19, color: NemoColors.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(i.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
              const SizedBox(height: 4),
              Text(i.body, style: const TextStyle(color: NemoColors.inkSoft, fontSize: 12.5, height: 1.35)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _recent(BuildContext context, AppState state) {
    final txns = state.transactions;
    if (txns.isEmpty) {
      return EmptyState(
        title: 'No transactions yet',
        body: 'Upload a bank statement or ask Nemo to log an expense — everything you add shows up here.',
        action: 'Upload a statement',
        icon: Icons.receipt_long_rounded,
        onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatementScreen())),
      );
    }
    return Column(
      children: [
        for (final t in txns.take(6)) _txnRow(t),
        const SizedBox(height: 4),
        NemoGhostButton(
          label: 'Upload a bank statement',
          icon: Icons.upload_file_rounded,
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatementScreen())),
        ),
      ],
    );
  }

  Widget _txnRow(Txn t) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: nemoCard(radius: 16),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: categoryColor(t.category, t.description.length).withValues(alpha: 0.25), borderRadius: BorderRadius.circular(12)),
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
    );
  }

  Widget _emptyWorkspace(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: nemoCard(),
      child: Column(
        children: [
          const NemoCharacter(size: 160, wave: true),
          const SizedBox(height: 8),
          const Text('Let\'s set up your workspace', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          const Text(
            'Add your income, expenses and goals — or upload a bank statement and Nemo will fill things in for you.',
            textAlign: TextAlign.center,
            style: TextStyle(color: NemoColors.muted, fontSize: 13.5, height: 1.45),
          ),
          const SizedBox(height: 20),
          NemoButton(
            label: 'Upload a bank statement',
            icon: Icons.upload_file_rounded,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatementScreen())),
          ),
          const SizedBox(height: 10),
          NemoGhostButton(
            label: 'Fill in my details',
            icon: Icons.edit_note_rounded,
            onPressed: () => context.read<AppState>().updateProfile((p) => p.onboardingComplete = false),
          ),
        ],
      ),
    );
  }
}

class _Qa {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _Qa(this.label, this.icon, this.onTap);
}

/// Picks Nemo's mood + message from the user's real numbers, so the dashboard
/// mascot is never generic.
(NemoMood, String, String) _nemoMood(FinancialProfile p, FinanceMetrics m) {
  if (p.savingsGoals.any((g) => g.done)) {
    return (NemoMood.celebrate, 'Celebrating with you!', 'You reached a savings goal — that deserves a moment. Let\'s aim for the next one.');
  }
  if (m.remaining < 0) {
    return (NemoMood.concerned, 'Let\'s ease the pressure', 'Your outgoings are ahead of your income this month by ${money(m.remaining.abs())}. I can find the easiest places to trim.');
  }
  final over = m.overBudgetCategories;
  if (over.isNotEmpty) {
    final top = over.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return (NemoMood.concerned, 'One budget slipped', '${top.key} is ${money(top.value)} past its limit. A small nudge here gets us back on track.');
  }
  if (m.savingsRate >= 20) {
    return (NemoMood.happy, 'You\'re saving well', 'You kept ${pct(m.savingsRate)} of your income this month. Tuck a little into a goal and watch it grow.');
  }
  if (m.budget > 0 && m.budgetUsedFrac <= 0.5 && m.remaining > 0) {
    return (NemoMood.happy, 'Comfortably on track', '${money(m.safeToSpend)} still available with ${m.daysLeft} days to go. You\'re pacing nicely.');
  }
  return (NemoMood.calm, 'Here with you', '${money(m.safeToSpend)} safe to spend over ${m.daysLeft} days. I\'ll keep an eye on the details.');
}

String _moodLabel(NemoMood m) {
  switch (m) {
    case NemoMood.celebrate:
      return 'cheering you on';
    case NemoMood.happy:
      return 'looking pleased';
    case NemoMood.thinking:
      return 'thinking it over';
    case NemoMood.concerned:
      return 'keeping a close eye';
    case NemoMood.calm:
      return 'calm and steady';
  }
}
