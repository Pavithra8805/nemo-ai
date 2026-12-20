import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/nemo_character.dart';
import 'history_screen.dart';
import 'money_screen.dart';
import 'notifications_screen.dart';
import 'privacy_screen.dart';
import 'statement_screen.dart';

/// The user's profile & workspace settings: review and edit the collected
/// financial profile, manage the statement, connect an optional LLM key and
/// reset the workspace.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          const Text('Profile', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -1)),
          const SizedBox(height: 16),
          _header(state, p),
          const SizedBox(height: 24),
          SectionHeader('Financial profile', action: 'Edit', trailingIcon: Icons.edit_outlined, onAction: () => _editField(context, state, 'all')),
          const SizedBox(height: 12),
          _group([
            _row(context, Icons.person_outline_rounded, 'Name', p.name.isEmpty ? '—' : p.name, () => _editField(context, state, 'name')),
            _row(context, Icons.cake_outlined, 'Age range', p.ageRange, () => _editField(context, state, 'age')),
            _row(context, Icons.work_outline_rounded, 'Employment', '${p.employmentStatus}${p.occupation.isNotEmpty ? ' · ${p.occupation}' : ''}', () => _editField(context, state, 'job')),
            _row(context, Icons.account_balance_wallet_rounded, 'Monthly income', money(p.monthlyIncome), () => _editField(context, state, 'income')),
            _row(context, Icons.category_outlined, 'Total expenses', money(p.totalExpenses), () => _editField(context, state, 'expenses')),
            _row(context, Icons.savings_outlined, 'Current savings', money(p.savings), () => _editField(context, state, 'savings')),
            _row(context, Icons.credit_card_rounded, 'Debt', money(p.debt), () => _editField(context, state, 'debt')),
            _row(context, Icons.flag_outlined, 'Goals', p.goals.isEmpty ? '—' : p.goals.join(', '), () => _editField(context, state, 'goals')),
            _row(context, Icons.savings_rounded, 'Budgets & goals', '${p.savingsGoals.length} goal${p.savingsGoals.length == 1 ? '' : 's'} · ${p.monthlyBudget > 0 ? money(p.monthlyBudget) : 'budget from income'}', () => _open(context, const MoneyScreen())),
          ]),
          const SizedBox(height: 20),
          const SectionHeader('Bank statement'),
          const SizedBox(height: 12),
          _statementCard(context, state),
          const SizedBox(height: 20),
          const SectionHeader('Nemo\'s brain'),
          const SizedBox(height: 12),
          _apiKeyCard(context, state),
          const SizedBox(height: 20),
          const SectionHeader('Preferences'),
          const SizedBox(height: 12),
          _group([
            _row(context, Icons.notifications_none_rounded, 'Notifications', _notifSummary(p), () => _open(context, const NotificationsScreen())),
            _row(context, Icons.forum_outlined, 'Conversation history', '${state.conversations.length} conversation${state.conversations.length == 1 ? '' : 's'}', () => _open(context, const HistoryScreen())),
            _row(context, Icons.lock_outline_rounded, 'Privacy', 'How your data is handled', () => _open(context, const PrivacyScreen())),
          ]),
          const SizedBox(height: 20),
          const SectionHeader('Workspace'),
          const SizedBox(height: 12),
          _group([
            _row(context, Icons.science_outlined, 'Load demo data', 'Preview a full workspace', () => _loadDemo(context, state)),
            _row(context, Icons.refresh_rounded, 'Redo onboarding', 'Start the guided setup again', () {
              state.updateProfile((pf) => pf.onboardingComplete = false);
            }),
            _row(context, Icons.logout_rounded, 'Sign out', state.email.isEmpty ? 'Local profile' : state.email, () => state.signOut()),
            _row(context, Icons.delete_forever_rounded, 'Reset everything', 'Erase all local data', () => _confirmReset(context, state), danger: true),
          ]),
          const SizedBox(height: 24),
          Center(
            child: Column(children: [
              const NemoAvatar(size: 40),
              const SizedBox(height: 8),
              const Text('Nemo · prototype', style: TextStyle(color: NemoColors.muted, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text('All data stays on your device', style: TextStyle(color: NemoColors.muted.withValues(alpha: 0.8), fontSize: 11.5)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _header(AppState state, FinancialProfile p) {
    final initial = p.name.trim().isEmpty ? 'N' : p.name.trim()[0].toUpperCase();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: NemoColors.ink, borderRadius: BorderRadius.circular(24)),
      child: Row(children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(color: NemoColors.mint, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text(initial, style: const TextStyle(color: NemoColors.ink, fontSize: 26, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name.isEmpty ? 'Your profile' : p.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            Text(state.email.isEmpty ? 'Local workspace' : state.email, style: const TextStyle(color: Colors.white60, fontSize: 12.5)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(
                p.onboardingComplete ? 'Workspace ready' : 'Setup incomplete',
                style: const TextStyle(color: NemoColors.mint, fontSize: 11, fontWeight: FontWeight.w800),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _group(List<Widget> children) {
    return Container(
      decoration: nemoCard(),
      child: Column(children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i != children.length - 1) const Divider(height: 1, color: NemoColors.line, indent: 62),
        ],
      ]),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  String _notifSummary(FinancialProfile p) {
    final on = [p.notifyBudget, p.notifySpending, p.notifyGoals, p.notifyMonthly].where((e) => e).length;
    return on == 0 ? 'All reminders off' : '$on of 4 reminders on';
  }

  Widget _row(BuildContext context, IconData icon, String title, String value, VoidCallback onTap, {bool danger = false}) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: danger ? NemoColors.coral.withValues(alpha: 0.22) : NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: NemoColors.ink, size: 19),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: danger ? const Color(0xFFC0492B) : NemoColors.ink)),
      subtitle: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: NemoColors.muted, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded, color: NemoColors.muted),
    );
  }

  Widget _statementCard(BuildContext context, AppState state) {
    final s = state.statement;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: nemoCard(),
      child: Column(children: [
        Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: NemoColors.coral.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.picture_as_pdf_rounded, color: NemoColors.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s?.ok == true ? s!.fileName : 'No statement uploaded', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text(
                s?.ok == true ? '${s!.transactions.length} transactions · ${s.pageCount} pages' : 'Upload a PDF to auto-fill your workspace',
                style: const TextStyle(color: NemoColors.muted, fontSize: 12),
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        NemoGhostButton(
          label: s?.ok == true ? 'Review statement' : 'Upload statement',
          icon: s?.ok == true ? Icons.fact_check_outlined : Icons.upload_file_rounded,
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatementScreen())),
        ),
      ]),
    );
  }

  Widget _apiKeyCard(BuildContext context, AppState state) {
    final connected = state.apiKey != null && state.apiKey!.isNotEmpty;
    final bg = connected ? NemoColors.mint.withValues(alpha: 0.28) : NemoColors.card;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: nemoCard(color: bg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(connected ? Icons.bolt_rounded : Icons.memory_rounded, color: NemoColors.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              connected ? 'Gemini LLM connected' : 'On-device engine',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Text(
          connected
              ? 'Nemo is using a real language model, and still falls back to the on-device engine offline.'
              : 'Nemo runs entirely on your device — private, instant and free. Optionally connect a Gemini API key for richer answers.',
          style: const TextStyle(color: NemoColors.inkSoft, fontSize: 12.5, height: 1.4),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: NemoGhostButton(
              label: connected ? 'Remove key' : 'Add API key',
              icon: connected ? Icons.close_rounded : Icons.vpn_key_outlined,
              onPressed: () {
                if (connected) {
                  state.setApiKey(null);
                  snack(context, 'API key removed');
                } else {
                  _askApiKey(context, state);
                }
              },
            ),
          ),
        ]),
      ]),
    );
  }

  void _askApiKey(BuildContext context, AppState state) {
    final c = TextEditingController();
    showNemoSheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Connect Gemini', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('Paste a Google AI Studio API key. It is stored only on this device.', style: TextStyle(color: NemoColors.muted, fontSize: 13)),
            const SizedBox(height: 16),
            NemoTextField(label: 'API key', hint: 'AIza…', controller: c, icon: Icons.vpn_key_outlined),
            const SizedBox(height: 18),
            NemoButton(
              label: 'Save key',
              onPressed: () {
                state.setApiKey(c.text);
                Navigator.pop(context);
                snack(context, 'Gemini connected');
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadDemo(BuildContext context, AppState state) async {
    await state.loadDemoData();
    if (context.mounted) snack(context, 'Demo workspace loaded');
  }

  void _confirmReset(BuildContext context, AppState state) {
    showNemoSheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reset everything?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const Text('This erases your profile, transactions and chat from this device. It can\'t be undone.', style: TextStyle(color: NemoColors.muted, height: 1.4)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: NemoGhostButton(label: 'Cancel', onPressed: () => Navigator.pop(context))),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: NemoButton(
                  label: 'Reset',
                  background: const Color(0xFFC0492B),
                  onPressed: () {
                    state.resetAll();
                    Navigator.pop(context);
                  },
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  void _editField(BuildContext context, AppState state, String field) {
    final p = state.profile;
    if (field == 'all' || field == 'expenses' || field == 'goals') {
      // These live in the guided flow — send the user there.
      state.updateProfile((pf) => pf.onboardingComplete = false);
      return;
    }
    final c = TextEditingController();
    String label = '';
    switch (field) {
      case 'name':
        label = 'Name';
        c.text = p.name;
        break;
      case 'age':
        label = 'Age range';
        c.text = p.ageRange;
        break;
      case 'job':
        label = 'Occupation';
        c.text = p.occupation;
        break;
      case 'income':
        label = 'Monthly income';
        c.text = p.monthlyIncome > 0 ? p.monthlyIncome.toStringAsFixed(0) : '';
        break;
      case 'savings':
        label = 'Current savings';
        c.text = p.savings > 0 ? p.savings.toStringAsFixed(0) : '';
        break;
      case 'debt':
        label = 'Debt';
        c.text = p.debt > 0 ? p.debt.toStringAsFixed(0) : '';
        break;
    }
    showNemoSheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit $label', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            NemoTextField(
              label: label,
              hint: label,
              controller: c,
              keyboardType: field == 'name' || field == 'age' || field == 'job' ? TextInputType.text : const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 18),
            NemoButton(
              label: 'Save',
              onPressed: () {
                final v = c.text.trim();
                final num = double.tryParse(v.replaceAll(',', '')) ?? 0;
                state.updateProfile((pf) {
                  switch (field) {
                    case 'name':
                      pf.name = v;
                      break;
                    case 'age':
                      pf.ageRange = v;
                      break;
                    case 'job':
                      pf.occupation = v;
                      break;
                    case 'income':
                      pf.monthlyIncome = num;
                      break;
                    case 'savings':
                      pf.savings = num;
                      break;
                    case 'debt':
                      pf.debt = num;
                      break;
                  }
                });
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
