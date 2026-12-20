import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Nemo's emotional state. Choosing a mood gives the mascot the right aura
/// colour, pacing and body language — so the character feels emotionally in
/// tune with the user's money situation.
enum NemoMood { calm, happy, thinking, celebrate, concerned }

/// Visual + motion recipe for each mood.
extension NemoMoodStyle on NemoMood {
  /// Loop length — livelier moods move faster.
  Duration get period {
    switch (this) {
      case NemoMood.calm:
        return const Duration(milliseconds: 2600);
      case NemoMood.happy:
        return const Duration(milliseconds: 2000);
      case NemoMood.thinking:
        return const Duration(milliseconds: 3200);
      case NemoMood.celebrate:
        return const Duration(milliseconds: 1200);
      case NemoMood.concerned:
        return const Duration(milliseconds: 3600);
    }
  }

  /// Aura tint.
  Color get aura {
    switch (this) {
      case NemoMood.calm:
        return NemoColors.mint;
      case NemoMood.happy:
        return NemoColors.mintDeep;
      case NemoMood.thinking:
        return NemoColors.sky;
      case NemoMood.celebrate:
        return const Color(0xFFF5D06F);
      case NemoMood.concerned:
        return NemoColors.coral;
    }
  }

  /// Base aura opacity.
  double get auraAlpha {
    switch (this) {
      case NemoMood.celebrate:
        return 0.5;
      case NemoMood.concerned:
        return 0.42;
      default:
        return 0.35;
    }
  }

  /// How far the body drifts up + down.
  double get floatAmp {
    switch (this) {
      case NemoMood.calm:
        return 0.035;
      case NemoMood.happy:
        return 0.05;
      case NemoMood.thinking:
        return 0.018;
      case NemoMood.celebrate:
        return 0.055;
      case NemoMood.concerned:
        return 0.014;
    }
  }

  /// Breathing scale amplitude.
  double get breatheAmp {
    switch (this) {
      case NemoMood.calm:
        return 0.015;
      case NemoMood.happy:
        return 0.025;
      case NemoMood.thinking:
        return 0.01;
      case NemoMood.celebrate:
        return 0.032;
      case NemoMood.concerned:
        return 0.008;
    }
  }

  /// Additional aura pulse as the loop progresses (value is the controller 0..1).
  double auraPulse(double value) {
    switch (this) {
      case NemoMood.celebrate:
        return 1 + math.sin(value * math.pi * 4) * 0.075;
      case NemoMood.happy:
        return 1 + math.sin(value * math.pi * 2) * 0.035;
      case NemoMood.thinking:
        return 1 - math.sin(value * math.pi * 2) * 0.022;
      default:
        return 1.0;
    }
  }
}

/// The Nemo mascot. Comes alive with a gentle float + breathing pulse, plus an
/// optional "speaking" aura used while Nemo is answering. Supply a [mood] to
/// change the mascot's aura colour and body language.
class NemoCharacter extends StatefulWidget {
  final double size;
  final bool wave;
  final bool speaking;
  final bool glow;
  final NemoMood mood;

  const NemoCharacter({
    super.key,
    this.size = 220,
    this.wave = false,
    this.speaking = false,
    this.glow = true,
    this.mood = NemoMood.calm,
  });

  @override
  State<NemoCharacter> createState() => _NemoCharacterState();
}

class _NemoCharacterState extends State<NemoCharacter> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.mood.period)..repeat();
  }

  @override
  void didUpdateWidget(covariant NemoCharacter old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) {
      _c
        ..duration = widget.mood.period
        ..repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asset = widget.wave ? 'assets/nemo_wave.png' : 'assets/nemo_character.png';
    final mood = widget.mood;
    final auraColor = mood.aura;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * math.pi * 2;
        final float = math.sin(t) * (widget.size * mood.floatAmp);
        final breathe = 1 + math.sin(t) * mood.breatheAmp;
        // Celebration adds a playful side-to-side wiggle.
        final wiggle = mood == NemoMood.celebrate ? math.sin(_c.value * math.pi * 8) * 0.05 : 0.0;
        final auraScale = widget.speaking
            ? 1 + math.sin(_c.value * math.pi * 6) * 0.06
            : mood.auraPulse(_c.value);
        return Transform.translate(
          offset: Offset(0, float),
          child: Transform.rotate(
            angle: wiggle,
            child: Transform.scale(
              scale: breathe,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (widget.glow)
                    Transform.scale(
                      scale: auraScale,
                      child: Container(
                        width: widget.size * 1.02,
                        height: widget.size * 1.02,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              auraColor.withValues(alpha: widget.speaking ? 0.6 : mood.auraAlpha),
                              auraColor.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Image.asset(asset, height: widget.size, fit: BoxFit.contain),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Small circular avatar used in the chat header and message rows.
class NemoAvatar extends StatelessWidget {
  final double size;
  final bool ring;
  const NemoAvatar({super.key, this.size = 42, this.ring = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: NemoColors.mint,
        border: ring ? Border.all(color: Colors.white, width: 2) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset('assets/nemo_character.png', fit: BoxFit.cover),
    );
  }
}

/// Three bouncing dots used while Nemo is "thinking".
class TypingDots extends StatefulWidget {
  final Color color;
  const TypingDots({super.key, this.color = NemoColors.ink});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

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
        children: List.generate(3, (i) {
          final phase = (_c.value + i / 3) % 1.0;
          final dy = -3 * math.sin(phase * math.pi);
          return Transform.translate(
            offset: Offset(0, dy),
            child: Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.4 + 0.6 * (1 - (phase - 0.5).abs() * 2)),
                shape: BoxShape.circle,
              ),
            ),
          );
        }),
      ),
    );
  }
}
