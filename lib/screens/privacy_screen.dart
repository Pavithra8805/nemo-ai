import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Privacy information (spec §9). Nemo is local-first — this screen states
/// plainly what is stored, where, and how to remove it.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nemoCard(color: NemoColors.mint.withValues(alpha: 0.30)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: const [
                Icon(Icons.lock_rounded, color: NemoColors.ink),
                SizedBox(width: 10),
                Text('Local-first by default', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              ]),
              const SizedBox(height: 10),
              const Text(
                'Your financial profile, transactions, budgets, goals and conversations are stored only on this device. Nemo works with no account and no server.',
                style: TextStyle(color: NemoColors.inkSoft, fontSize: 13, height: 1.45),
              ),
            ]),
          ),
          const SizedBox(height: 22),
          const SectionHeader('How your data is handled'),
          const SizedBox(height: 12),
          _point(Icons.phone_android_rounded, 'On your device', 'Everything you enter lives in this app\'s local storage on your phone.'),
          _point(Icons.picture_as_pdf_rounded, 'Statements processed locally', 'Uploaded PDF bank statements are read on-device to pull out transactions — the file is never uploaded anywhere.'),
          _point(Icons.memory_rounded, 'AI runs on-device', 'Nemo\'s answers are generated locally, so nothing about your money leaves your phone.'),
          _point(Icons.vpn_key_outlined, 'Optional LLM connection', 'If you add a Gemini API key in Profile, only the summary needed to answer your question is sent to Google. Remove the key any time to go fully offline.'),
          _point(Icons.delete_outline_rounded, 'You stay in control', 'Reset your workspace or clear conversations at any time from Profile — the data is gone immediately.'),
          const SizedBox(height: 24),
          const SectionHeader('Manage your data'),
          const SizedBox(height: 12),
          _action(context, Icons.cleaning_services_rounded, 'Clear conversation history', 'Delete every chat with Nemo', () async {
            await context.read<AppState>().clearAllConversations();
            if (context.mounted) snack(context, 'Conversation history cleared');
          }),
          const SizedBox(height: 10),
          _action(context, Icons.delete_forever_rounded, 'Reset the whole workspace', 'Erase your profile and all data', () {
            _confirmReset(context);
          }, danger: true),
          const SizedBox(height: 26),
          const Center(
            child: Text('Nemo · prototype\nBuilt for the Humanity Founders challenge', textAlign: TextAlign.center,
              style: TextStyle(color: NemoColors.muted, fontSize: 11.5, height: 1.5)),
          ),
        ],
      ),
    );
  }

  Widget _point(IconData icon, String title, String body) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: nemoCard(),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 19, color: NemoColors.ink),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(color: NemoColors.inkSoft, fontSize: 12.5, height: 1.35)),
        ])),
      ]),
    );
  }

  Widget _action(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap, {bool danger = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: nemoCard(color: danger ? NemoColors.coral.withValues(alpha: 0.20) : NemoColors.card),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: danger ? NemoColors.coral.withValues(alpha: 0.3) : NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 19, color: NemoColors.ink),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: danger ? const Color(0xFFC0492B) : NemoColors.ink)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: NemoColors.muted, fontSize: 12)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: NemoColors.muted),
        ]),
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showNemoSheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reset everything?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const Text('This erases your profile, transactions, goals and chats from this device. It can\'t be undone.', style: TextStyle(color: NemoColors.muted, height: 1.4)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: NemoGhostButton(label: 'Cancel', onPressed: () => Navigator.pop(context))),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: NemoButton(
                  label: 'Reset',
                  background: const Color(0xFFC0492B),
                  onPressed: () async {
                    await context.read<AppState>().resetAll();
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
