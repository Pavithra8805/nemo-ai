import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/nemo_character.dart';

/// The opening experience. Sets the brand, introduces Nemo and its purpose, and
/// fades beautifully into the app.
class SplashScreen extends StatefulWidget {
  final VoidCallback onContinue;
  const SplashScreen({super.key, required this.onContinue});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(parent: _c, curve: const Interval(0, 0.7, curve: Curves.easeOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0E2620), Color(0xFF16382E)],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(26, 20, 26, 30),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('Nemo', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: mint.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                                child: const Text('AI money companion', style: TextStyle(color: mint, fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 34),
                          Center(
                            child: SlideTransition(
                              position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(_fade),
                              child: const NemoCharacter(size: 236, speaking: true),
                            ),
                          ),
                          const SizedBox(height: 26),
                          const Text(
                            'Money made\nfeel simple.',
                            style: TextStyle(color: Colors.white, fontSize: 44, height: 1.0, fontWeight: FontWeight.w800, letterSpacing: -2),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Nemo turns your paycheck into a calm, clear plan — a companion that explains your money and helps you decide.',
                            style: TextStyle(color: Colors.white70, fontSize: 15.5, height: 1.45),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: const [
                              _FeatureChip(icon: Icons.insights_rounded, label: 'Smart insights'),
                              _FeatureChip(icon: Icons.upload_file_rounded, label: 'Bank statements'),
                              _FeatureChip(icon: Icons.chat_bubble_rounded, label: 'Ask Nemo'),
                            ],
                          ),
                          const SizedBox(height: 26),
                          SizedBox(
                            height: 58,
                            width: double.infinity,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: mint,
                                foregroundColor: ink,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                              ),
                              onPressed: widget.onContinue,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Get started', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward_rounded, size: 20),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Row(children: [
            Icon(icon, size: 15, color: mint),
            const SizedBox(width: 7),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
