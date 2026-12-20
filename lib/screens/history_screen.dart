import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Conversation history (spec §7) — the user can revisit, continue, start or
/// delete any past thread with Nemo. Tapping a thread opens it in the chat.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final convos = [...state.conversations]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conversations', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        actions: [
          IconButton(
            tooltip: 'New conversation',
            onPressed: () async {
              await state.newConversation();
              if (context.mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      body: convos.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: EmptyState(
                title: 'No conversations yet',
                body: 'Your chats with Nemo will appear here so you can pick up exactly where you left off.',
                icon: Icons.forum_outlined,
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                NemoButton(
                  label: 'Start a new conversation',
                  icon: Icons.add_rounded,
                  onPressed: () async {
                    await state.newConversation();
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
                const SizedBox(height: 20),
                for (final c in convos) _tile(context, state, c),
              ],
            ),
    );
  }

  Widget _tile(BuildContext context, AppState state, Conversation c) {
    final active = c.id == state.activeConversationId;
    final count = c.messages.length;
    return GestureDetector(
      onTap: () async {
        await state.openConversation(c.id);
        if (context.mounted) Navigator.pop(context);
      },
      onLongPress: () => _menu(context, state, c),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: nemoCard(color: active ? NemoColors.mint.withValues(alpha: 0.30) : NemoColors.card),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: active ? NemoColors.ink : NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(13)),
              child: Icon(Icons.chat_bubble_outline_rounded, size: 19, color: active ? NemoColors.mint : NemoColors.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 3),
                  Text(c.preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: NemoColors.muted, fontSize: 12.5)),
                  const SizedBox(height: 5),
                  Row(children: [
                    Text(_ago(c.updatedAt), style: const TextStyle(color: NemoColors.muted, fontSize: 11)),
                    if (count > 0) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.circle, size: 3, color: NemoColors.muted),
                      const SizedBox(width: 6),
                      Text('$count message${count == 1 ? '' : 's'}', style: const TextStyle(color: NemoColors.muted, fontSize: 11)),
                    ],
                  ]),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _menu(context, state, c),
              icon: const Icon(Icons.more_horiz_rounded, color: NemoColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  void _menu(BuildContext context, AppState state, Conversation c) {
    showNemoSheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(c.preview, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: NemoColors.muted, fontSize: 13, height: 1.4)),
            const SizedBox(height: 20),
            NemoButton(
              label: 'Continue this chat',
              icon: Icons.arrow_forward_rounded,
              onPressed: () async {
                await state.openConversation(c.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
            const SizedBox(height: 10),
            NemoGhostButton(label: 'Rename', icon: Icons.edit_outlined, onPressed: () {
              Navigator.pop(context);
              _rename(context, state, c);
            }),
            const SizedBox(height: 10),
            NemoGhostButton(label: 'Delete conversation', icon: Icons.delete_outline_rounded, onPressed: () async {
              await state.deleteConversation(c.id);
              if (context.mounted) Navigator.pop(context);
            }),
          ],
        ),
      ),
    );
  }

  void _rename(BuildContext context, AppState state, Conversation c) {
    final t = TextEditingController(text: c.title);
    showNemoSheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Rename conversation', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            NemoTextField(label: 'Title', hint: 'Conversation title', controller: t),
            const SizedBox(height: 20),
            NemoButton(label: 'Save', onPressed: () async {
              await state.renameConversation(c.id, t.text);
              if (context.mounted) Navigator.pop(context);
            }),
          ],
        ),
      ),
    );
  }

  static String _ago(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${d.day}/${d.month}/${d.year}';
  }
}
