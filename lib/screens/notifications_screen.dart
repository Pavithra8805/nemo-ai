import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/finance_engine.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Daily experience & reminders (spec §8). Users manage what Nemo nudges them
/// about, and see a live preview of the reminders those preferences produce
/// from their own numbers.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;
    final reminders = state.reminders;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nemoCard(color: NemoColors.mint.withValues(alpha: 0.30)),
            child: Row(children: [
              const Icon(Icons.notifications_active_rounded, color: NemoColors.ink),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Nemo checks in on your money and nudges you before things drift. Choose what matters to you.',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, height: 1.4),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 22),
          const SectionHeader('Reminders'),
          const SizedBox(height: 12),
          Container(
            decoration: nemoCard(),
            child: Column(children: [
              _toggle(
                Icons.account_balance_wallet_rounded,
                'Budget reminders',
                'When you get close to, or pass, your monthly budget',
                p.notifyBudget,
                (v) => state.setNotifyPref(budget: v),
              ),
              const Divider(height: 1, color: NemoColors.line, indent: 62),
              _toggle(
                Icons.trending_down_rounded,
                'Spending limit alerts',
                'When a category goes past its limit',
                p.notifySpending,
                (v) => state.setNotifyPref(spending: v),
              ),
              const Divider(height: 1, color: NemoColors.line, indent: 62),
              _toggle(
                Icons.flag_rounded,
                'Savings goal reminders',
                'Progress updates toward your goals',
                p.notifyGoals,
                (v) => state.setNotifyPref(goals: v),
              ),
              const Divider(height: 1, color: NemoColors.line, indent: 62),
              _toggle(
                Icons.calendar_month_rounded,
                'Monthly summary',
                'A recap of your income and spending each month',
                p.notifyMonthly,
                (v) => state.setNotifyPref(monthly: v),
              ),
            ]),
          ),
          const SizedBox(height: 24),
          SectionHeader('What Nemo would send', action: '${reminders.length}'),
          const SizedBox(height: 12),
          if (reminders.isEmpty)
            const EmptyState(
              title: 'Nothing to nudge you about',
              body: 'Turn reminders on above, or add more of your financial detail, and Nemo\'s check-ins will show up here.',
              icon: Icons.notifications_none_rounded,
            )
          else
            for (final r in reminders) _reminderCard(r),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'Reminders appear here and on your dashboard. Push notifications\nwhere supported mirror exactly these check-ins.',
              textAlign: TextAlign.center,
              style: TextStyle(color: NemoColors.muted, fontSize: 11.5, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggle(IconData icon, String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeThumbColor: NemoColors.ink,
      activeTrackColor: NemoColors.mint,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      secondary: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 19, color: NemoColors.ink),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
      subtitle: Text(subtitle, style: const TextStyle(color: NemoColors.muted, fontSize: 12, height: 1.35)),
    );
  }

  Widget _reminderCard(Reminder r) {
    final Color tint;
    final IconData icon;
    switch (r.kind) {
      case ReminderKind.budget:
        tint = NemoColors.sky.withValues(alpha: 0.32);
        icon = Icons.account_balance_wallet_rounded;
        break;
      case ReminderKind.spending:
        tint = NemoColors.coral.withValues(alpha: 0.28);
        icon = Icons.warning_amber_rounded;
        break;
      case ReminderKind.goal:
        tint = NemoColors.mint.withValues(alpha: 0.35);
        icon = Icons.flag_rounded;
        break;
      case ReminderKind.monthly:
        tint = NemoColors.lavender.withValues(alpha: 0.32);
        icon = Icons.calendar_month_rounded;
        break;
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
              Text(r.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
              const SizedBox(height: 4),
              Text(r.body, style: const TextStyle(color: NemoColors.inkSoft, fontSize: 12.5, height: 1.35)),
            ]),
          ),
        ],
      ),
    );
  }
}
