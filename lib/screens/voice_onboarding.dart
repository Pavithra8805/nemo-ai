import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/nemo_character.dart';

/// Voice mode: Nemo asks the key questions out loud and the user simply speaks.
/// Speech is captured with on-device recognition; quick-reply chips and a typed
/// fallback keep it usable even without microphone permission.
class VoiceOnboarding extends StatefulWidget {
  final VoidCallback onDone;
  final VoidCallback onExit;
  const VoiceOnboarding({super.key, required this.onDone, required this.onExit});

  @override
  State<VoiceOnboarding> createState() => _VoiceOnboardingState();
}

class _Question {
  final String prompt;
  final String hint;
  final List<String> quick;
  final void Function(AppState, String) apply;
  const _Question(this.prompt, this.hint, this.quick, this.apply);
}

class _VoiceOnboardingState extends State<VoiceOnboarding> {
  final SpeechToText _speech = SpeechToText();
  bool _available = false;
  bool _listening = false;
  String _heard = '';
  int _qi = 0;

  late final List<_Question> _questions = [
    _Question(
      'First up — what should I call you?',
      'Say your name',
      const [],
      (s, v) {
        final name = v.trim();
        if (name.isNotEmpty) s.editProfile((p) => p.name = _titleCase(name));
      },
    ),
    _Question(
      'Nice to meet you. What do you earn each month?',
      'Say an amount, e.g. "fifty thousand"',
      const ['₹25,000', '₹50,000', '₹85,000', '₹1,20,000'],
      (s, v) {
        final a = _amount(v);
        if (a != null) s.editProfile((p) => p.monthlyIncome = a);
      },
    ),
    _Question(
      'How much is your rent or housing each month?',
      'Say an amount or "none"',
      const ['None', '₹10,000', '₹22,000', '₹35,000'],
      (s, v) {
        final a = _amount(v) ?? 0;
        s.editProfile((p) => p.expenses[ExpenseCategory.rent] = a);
      },
    ),
    _Question(
      'And roughly what do you spend on everything else each month?',
      'Groceries, transport, bills, fun…',
      const ['₹10,000', '₹18,000', '₹25,000'],
      (s, v) {
        final a = _amount(v) ?? 0;
        s.editProfile((p) => p.expenses[ExpenseCategory.other] = a);
      },
    ),
    _Question(
      'How much have you saved so far?',
      'Even a rough number is fine',
      const ['₹0', '₹50,000', '₹1,50,000'],
      (s, v) {
        final a = _amount(v) ?? 0;
        s.editProfile((p) => p.savings = a);
      },
    ),
    _Question(
      'Last one — what\'s your main money goal right now?',
      'e.g. "build an emergency fund"',
      const ['Build savings', 'Reduce debt', 'Save for a major purchase'],
      (s, v) {
        final g = _titleCase(v.trim());
        if (g.isEmpty) return;
        final match = const [
          'Build savings',
          'Reduce unnecessary spending',
          'Manage monthly expenses',
          'Reduce debt',
          'Save for a major purchase',
          'Improve overall financial wellness',
          'Build an emergency fund',
        ].firstWhere((o) => g.toLowerCase().contains(o.toLowerCase().split(' ').first), orElse: () => g);
        s.editProfile((p) {
          if (!p.goals.contains(match)) p.goals.add(match);
        });
      },
    ),
  ];

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      final ok = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            if (_listening) _finishListening();
          }
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
      if (mounted) setState(() => _available = ok);
    } catch (_) {
      if (mounted) setState(() => _available = false);
    }
  }

  void _finishListening() async {
    if (!mounted) return;
    setState(() => _listening = false);
    final heard = _heard.trim();
    if (heard.isEmpty) return;
    _submit(heard);
  }

  Future<void> _toggleListen() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    _heard = '';
    setState(() => _listening = true);
    if (!_available) {
      // No mic — nudge to chips/typing after a moment.
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) setState(() => _listening = false);
      return;
    }
    await _speech.listen(
      onResult: (SpeechRecognitionResult r) {
        if (mounted) setState(() => _heard = r.recognizedWords);
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenFor: const Duration(seconds: 6),
        pauseFor: const Duration(seconds: 3),
        localeId: 'en_IN',
      ),
    );
  }

  void _submit(String value) {
    final s = context.read<AppState>();
    _questions[_qi].apply(s, value);
    _heard = '';
    if (_qi < _questions.length - 1) {
      setState(() => _qi++);
    } else {
      s.editProfile((p) => p.preferredMode = 'voice');
      s.saveProfile();
      widget.onDone();
    }
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _questions[_qi];
    final progress = (_qi + 1) / _questions.length;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0E2620), Color(0xFF173A2F)]),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(onPressed: widget.onExit, icon: const Icon(Icons.close_rounded, color: Colors.white70)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                      child: Row(children: [
                        const Icon(Icons.graphic_eq_rounded, size: 15, color: mint),
                        const SizedBox(width: 6),
                        Text('Voice mode  ${_qi + 1}/${_questions.length}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    color: mint,
                  ),
                ),
                const Spacer(),
                NemoCharacter(size: 190, speaking: _listening, wave: true),
                const SizedBox(height: 26),
                Text(
                  q.prompt,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800, height: 1.25, letterSpacing: -0.8),
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _listening
                      ? _Waveform()
                      : Text(q.hint, key: ValueKey(q.hint), style: const TextStyle(color: Colors.white60, fontSize: 14)),
                ),
                if (_heard.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
                    child: Text('"$_heard"', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ],
                const SizedBox(height: 26),
                _MicButton(listening: _listening, onTap: _toggleListen),
                const SizedBox(height: 18),
                if (q.quick.isNotEmpty)
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: q.quick
                        .map((o) => GestureDetector(
                              onTap: () => _submit(o),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                                ),
                                child: Text(o, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                              ),
                            ))
                        .toList(),
                  ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => _submit('skip'),
                  child: const Text('Skip this question', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w600)),
                ),
                if (!_available)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Mic not available — tap a suggestion or switch to Manual mode.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11.5),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MicButton extends StatefulWidget {
  final bool listening;
  final VoidCallback onTap;
  const _MicButton({required this.listening, required this.onTap});

  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final pulse = widget.listening ? 1 + math.sin(_c.value * math.pi * 2) * 0.12 : 1.0;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (widget.listening)
                Transform.scale(
                  scale: pulse,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: mint.withValues(alpha: 0.22)),
                  ),
                ),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.listening ? coral : mint,
                ),
                child: Icon(widget.listening ? Icons.stop_rounded : Icons.mic_rounded, color: ink, size: 32),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Waveform extends StatefulWidget {
  @override
  State<_Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<_Waveform> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (i) {
          final h = 8 + 22 * (0.5 + 0.5 * math.sin((_c.value * math.pi * 2) + i));
          return Container(
            width: 5,
            height: h,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(color: mint, borderRadius: BorderRadius.circular(4)),
          );
        }),
      ),
    );
  }
}

double? _amount(String raw) {
  final s = raw.toLowerCase().replaceAll(',', '').replaceAll('₹', '').replaceAll('rs', '').trim();
  if (s.isEmpty || s.contains('skip') || s.contains('none') || s.contains('no ')) return null;
  final m = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(s);
  if (m == null) return null;
  var v = double.parse(m.group(1)!);
  if (s.contains('lakh') || s.contains('lac')) {
    v *= 100000;
  } else if (s.contains('crore')) {
    v *= 10000000;
  } else if (s.contains('thousand') || RegExp(r'\bk\b').hasMatch(s)) {
    if (v < 1000) v *= 1000;
  }
  return v;
}

String _titleCase(String s) => s
    .split(' ')
    .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');
