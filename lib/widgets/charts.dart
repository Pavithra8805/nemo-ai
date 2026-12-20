import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Colours used to tint the spending donut, in a fixed, pleasant order.
const chartPalette = <Color>[
  NemoColors.mintDeep,
  NemoColors.coral,
  NemoColors.sky,
  NemoColors.lavender,
  Color(0xFFF5D06F),
  Color(0xFF6FCF97),
  Color(0xFFEB7FB1),
  Color(0xFFB0B7C3),
  Color(0xFF8E9B7A),
  Color(0xFF5B7DB1),
];

/// A soft donut chart of category spending with a central label.
class DonutChart extends StatelessWidget {
  final Map<String, double> data;
  final double size;
  final String centerTitle;
  final String centerValue;
  final bool animate;

  const DonutChart({
    super.key,
    required this.data,
    this.size = 190,
    this.centerTitle = 'Spent',
    this.centerValue = '',
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.where((e) => e.value > 0).toList();
    final values = entries.map((e) => e.value).toList();
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: animate ? const Duration(milliseconds: 950) : Duration.zero,
            curve: Curves.easeOutCubic,
            builder: (_, t, _) => CustomPaint(
              size: Size(size, size),
              painter: _DonutPainter(values, t),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(centerTitle, style: const TextStyle(color: NemoColors.muted, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(centerValue, style: const TextStyle(color: NemoColors.ink, fontSize: 20, fontWeight: FontWeight.w900)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final double progress;
  _DonutPainter(this.values, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 12;
    const stroke = 22.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (total <= 0) {
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = NemoColors.line
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      return;
    }

    // Track
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = NemoColors.surfaceAlt
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    var start = -math.pi / 2;
    const gap = 0.045;
    for (var i = 0; i < values.length; i++) {
      final full = (values[i] / total) * (math.pi * 2);
      // Segments sweep in as the animation progresses, so the ring draws itself.
      final sweep = full * progress;
      if (sweep <= 0.001) {
        start += full;
        continue;
      }
      final paint = Paint()
        ..color = chartPalette[i % chartPalette.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, start + gap / 2, (sweep - gap).clamp(0.01, math.pi * 2), false, paint);
      start += full;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.values != values || old.progress != progress;
}

/// A minimal rounded bar chart used for the "cash flow" trend.
class MiniBarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final double height;

  const MiniBarChart({
    super.key,
    required this.values,
    this.labels = const [],
    this.height = 150,
  });

  @override
  Widget build(BuildContext context) {
    final maxV = values.isEmpty ? 1.0 : values.reduce(math.max);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (i) {
          final frac = maxV == 0 ? 0.0 : values[i] / maxV;
          final isLast = i == values.length - 1;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '₹${(values[i] / 1000).toStringAsFixed(0)}k',
                    style: const TextStyle(fontSize: 9, color: NemoColors.muted, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: frac),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => Container(
                      height: (height - 34) * v + 4,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: isLast
                              ? [NemoColors.mintDeep, NemoColors.mint]
                              : [NemoColors.inkSoft, NemoColors.ink],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  if (labels.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(labels[i], style: const TextStyle(fontSize: 10, color: NemoColors.muted)),
                  ],
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// A circular progress ring used for goal progress / savings rate.
class ProgressRing extends StatelessWidget {
  final double value; // 0..1
  final double size;
  final double stroke;
  final Widget? child;
  final Color color;

  const ProgressRing({
    super.key,
    required this.value,
    this.size = 84,
    this.stroke = 9,
    this.color = NemoColors.mintDeep,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(size: Size(size, size), painter: _RingPainter(v, stroke, color)),
            ?child,
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final double stroke;
  final Color color;
  _RingPainter(this.value, this.stroke, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = NemoColors.surfaceAlt
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value;
}

/// Smooth line + area sparkline for a soft "trend" feel.
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;
  final bool animate;

  const Sparkline({
    super.key,
    required this.values,
    this.color = NemoColors.mintDeep,
    this.height = 70,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: animate
          ? TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 950),
              curve: Curves.easeOutCubic,
              builder: (_, t, _) => CustomPaint(painter: _SparkPainter(values, color, t)),
            )
          : CustomPaint(painter: _SparkPainter(values, color, 1)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final double progress;
  _SparkPainter(this.values, this.color, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = values.reduce(math.max);
    final minV = values.reduce(math.min);
    final range = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    final step = size.width / (values.length - 1);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * step;
      final y = size.height - ((values[i] - minV) / range) * (size.height - 10) - 5;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    // Reveal the line from left to right as the animation progresses.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => old.values != values || old.progress != progress;
}
