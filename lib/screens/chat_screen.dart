import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/ai_engine.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/nemo_character.dart';
import 'history_screen.dart';

/// Chat with Nemo. Answers are grounded in the user's real numbers and can
/// apply actions — logging an expense, setting a goal or changing income —
/// straight into the workspace.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _thinking = false;
  bool _greeted = false;

  static const _suggestions = [
    'Where does my money go?',
    'Can I afford ₹15,000?',
    'How much can I spend?',
    'Give me a monthly summary',
    'Log ₹300 for coffee',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_greeted) return;
    _greeted = true;
    final state = context.read<AppState>();
    if (state.chat.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) state.addChat(ChatMessage(fromUser: false, text: AiEngine.greeting(state.profile, state.metrics)));
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _thinking) return;
    final state = context.read<AppState>();
    _controller.clear();
    await state.addChat(ChatMessage(fromUser: true, text: text));
    setState(() => _thinking = true);
    _scrollToEnd();

    final res = await AiEngine.respond(
      message: text,
      profile: state.profile,
      txns: state.transactions,
      metrics: state.metrics,
      apiKey: state.apiKey,
    );
    for (final a in res.actions) {
      await state.applyNemoAction(a);
    }
    if (!mounted) return;
    setState(() => _thinking = false);
    await state.addChat(ChatMessage(
      fromUser: false,
      text: res.text,
      actions: res.actions.map((a) => a.type).toList(),
    ));
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 80, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final msgs = state.chat;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          const NemoAvatar(size: 42, ring: false),
          const SizedBox(width: 10),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Nemo AI', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            Row(children: [
              Icon(Icons.circle, size: 8, color: NemoColors.mintDeep),
              SizedBox(width: 5),
              Text('Your money companion', style: TextStyle(fontSize: 11, color: NemoColors.muted)),
            ]),
          ]),
        ]),
        actions: [
          IconButton(
            tooltip: 'Conversations',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            tooltip: 'Clear this chat',
            onPressed: msgs.isEmpty ? null : () => _confirmClear(context, state),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
              itemCount: msgs.length + (_thinking ? 1 : 0),
              itemBuilder: (_, i) {
                if (i >= msgs.length) return _bubbleThinking();
                return _bubble(msgs[i]);
              },
            ),
          ),
          if (msgs.length <= 1) _suggestionBar(),
          _inputBar(),
        ],
      ),
    );
  }

  Widget _bubble(ChatMessage m) {
    final me = m.fromUser;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!me) ...[const NemoAvatar(size: 30), const SizedBox(width: 8)],
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 300),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: me ? inkGradient : null,
                color: me ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(me ? 18 : 4),
                  bottomRight: Radius.circular(me ? 4 : 18),
                ),
                border: me ? null : Border.all(color: NemoColors.line),
                boxShadow: me
                    ? [BoxShadow(color: NemoColors.ink.withValues(alpha: 0.20), blurRadius: 14, offset: const Offset(0, 7))]
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.text,
                    style: TextStyle(color: me ? Colors.white : NemoColors.ink, height: 1.4, fontSize: 14),
                  ),
                  if (!me && m.actions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final a in m.actions) _actionTag(a),
                    ]),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionTag(String type) {
    const labels = {
      'log_expense': 'Logged expense',
      'set_goal': 'Goal added',
      'set_income': 'Income updated',
      'check_affordability': 'Checked',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: NemoColors.mint.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.check_rounded, size: 13, color: NemoColors.ink),
        const SizedBox(width: 4),
        Text(labels[type] ?? 'Done', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
      ]),
    );
  }

  Widget _bubbleThinking() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const NemoAvatar(size: 30),
          const SizedBox(width: 8),
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(18),
              ),
              border: Border.all(color: NemoColors.line),
            ),
            child: const TypingDots(),
          ),
        ],
      ),
    );
  }

  Widget _suggestionBar() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: _suggestions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => ActionChip(
          label: Text(_suggestions[i], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
          onPressed: _thinking ? null : () => _send(_suggestions[i]),
          backgroundColor: NemoColors.surfaceAlt,
          side: const BorderSide(color: NemoColors.line),
        ),
      ),
    );
  }

  Widget _inputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: NemoColors.line)),
        boxShadow: [BoxShadow(color: Color(0x0F0F2A22), blurRadius: 20, offset: Offset(0, -6))],
      ),
      child: SafeArea(
        top: false,
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              style: const TextStyle(fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'Ask Nemo anything…',
                filled: true,
                fillColor: NemoColors.cream,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _thinking ? null : () => _send(),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: inkGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: NemoColors.ink.withValues(alpha: 0.28), blurRadius: 14, offset: const Offset(0, 7))],
              ),
              child: const Icon(Icons.arrow_upward_rounded, color: Colors.white),
            ),
          ),
        ]),
      ),
    );
  }

  void _confirmClear(BuildContext context, AppState state) {
    showNemoSheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Clear this chat?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const Text('Your financial data stays. Only the conversation is removed.', style: TextStyle(color: NemoColors.muted)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: NemoGhostButton(label: 'Cancel', onPressed: () => Navigator.pop(context))),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: NemoButton(
                  label: 'Clear chat',
                  onPressed: () {
                    state.clearChat();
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
}
