import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../theme.dart';

/// Primary CTA used across the app: a soft gradient surface with a tactile
/// press-down micro-interaction.
class NemoButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Gradient? gradient;
  final Color? background;
  final Color foreground;

  const NemoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.gradient,
    this.background,
    this.foreground = Colors.white,
  });

  @override
  State<NemoButton> createState() => _NemoButtonState();
}

class _NemoButtonState extends State<NemoButton> {
  bool _down = false;

  bool get _enabled => !widget.loading && widget.onPressed != null;

  void _setDown(bool v) {
    if (!_enabled || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.onPressed != null;
    // A solid `background` overrides the default gradient (used for destructive actions).
    final grad = widget.background == null ? (widget.gradient ?? inkGradient) : null;
    final solid = widget.background;
    return GestureDetector(
      onTapDown: (_) => _setDown(true),
      onTapUp: (_) => _setDown(false),
      onTapCancel: () => _setDown(false),
      onTap: _enabled
          ? () {
              HapticFeedback.lightImpact();
              widget.onPressed!();
            }
          : null,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          height: 58,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: active ? grad : null,
            color: active ? solid : NemoColors.ink.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(18),
            boxShadow: active
                ? [BoxShadow(color: (solid ?? NemoColors.ink).withValues(alpha: 0.26), blurRadius: 20, offset: const Offset(0, 10))]
                : null,
          ),
          child: widget.loading
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[Icon(widget.icon, size: 20, color: widget.foreground), const SizedBox(width: 8)],
                    Text(widget.label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: widget.foreground)),
                  ],
                ),
        ),
      ),
    );
  }
}

class NemoGhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  const NemoGhostButton({super.key, required this.label, this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: NemoColors.ink,
          side: const BorderSide(color: NemoColors.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 8)],
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final IconData? trailingIcon;
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.trailingIcon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: NemoColors.ink, letterSpacing: -0.4)),
        const Spacer(),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Row(children: [
              Text(action!, style: const TextStyle(fontSize: 13, color: NemoColors.muted, fontWeight: FontWeight.w700)),
              if (trailingIcon != null) ...[const SizedBox(width: 3), Icon(trailingIcon, size: 16, color: NemoColors.muted)],
            ]),
          ),
      ],
    );
  }
}

/// A pill the user can pick (single or multi select).
class NemoChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  const NemoChip({super.key, required this.label, required this.selected, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? NemoColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? NemoColors.ink : NemoColors.line),
          boxShadow: selected
              ? [BoxShadow(color: NemoColors.ink.withValues(alpha: 0.22), blurRadius: 14, offset: const Offset(0, 7))]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 17, color: selected ? NemoColors.mint : NemoColors.ink),
              const SizedBox(width: 7),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : NemoColors.ink,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              const Icon(Icons.check_rounded, size: 15, color: NemoColors.mint),
            ],
          ],
        ),
      ),
    );
  }
}

/// Labelled text field with the Nemo rounded style.
class NemoTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController? controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? prefix;
  final void Function(String)? onChanged;
  final TextInputFormatter? formatter;
  final IconData? icon;
  final int maxLines;

  const NemoTextField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.obscure = false,
    this.keyboardType,
    this.prefix,
    this.onChanged,
    this.formatter,
    this.icon,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          maxLines: maxLines,
          onChanged: onChanged,
          inputFormatters: formatter == null ? null : [formatter!],
          style: const TextStyle(fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            prefixText: prefix,
            prefixStyle: const TextStyle(color: NemoColors.ink, fontWeight: FontWeight.w800),
            prefixIcon: icon == null ? null : Icon(icon, color: NemoColors.ink, size: 20),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: NemoColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: NemoColors.ink, width: 1.6),
            ),
          ),
        ),
      ],
    );
  }
}

/// Big number input that formats with thousands separators as you type.
class MoneyField extends StatefulWidget {
  final String label;
  final String hint;
  final double value;
  final ValueChanged<double> onChanged;

  const MoneyField({super.key, required this.label, required this.hint, required this.value, required this.onChanged});

  @override
  State<MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<MoneyField> {
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: widget.value > 0 ? _fmt(widget.value) : '');
  }

  @override
  void didUpdateWidget(covariant MoneyField old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) {
      final parsed = double.tryParse(_c.text.replaceAll(',', '')) ?? 0;
      if (parsed != widget.value && !_c.text.endsWith(',')) {
        _c.text = widget.value > 0 ? _fmt(widget.value) : '';
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _fmt(double v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return NemoTextField(
      label: widget.label,
      hint: widget.hint,
      controller: _c,
      prefix: '₹ ',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (v) => widget.onChanged(double.tryParse(v.replaceAll(',', '')) ?? 0),
      formatter: FilteringTextInputFormatter.allow(RegExp(r'[\d,]')),
    );
  }
}

/// Nicely presented key metric.
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color tint;
  final String? sub;
  const StatCard({super.key, required this.label, required this.value, required this.icon, required this.tint, this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: nemoCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [tint, Color.lerp(tint, Colors.white, 0.5)!],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: NemoColors.ink),
          ),
          const SizedBox(height: 12),
          Text(label, style: const TextStyle(color: NemoColors.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: NemoColors.ink, letterSpacing: -0.5)),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!, style: const TextStyle(fontSize: 11, color: NemoColors.muted)),
          ],
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;
  final IconData icon;

  const EmptyState({super.key, required this.title, required this.body, this.action, this.onAction, this.icon = Icons.auto_awesome_rounded});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: nemoCard(),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: NemoColors.mint.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(18)),
            child: Icon(icon, color: NemoColors.ink),
          ),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 6),
          Text(body, textAlign: TextAlign.center, style: const TextStyle(color: NemoColors.muted, fontSize: 13, height: 1.4)),
          if (action != null && onAction != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: NemoColors.mint,
                  foregroundColor: NemoColors.ink,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: onAction,
                child: Text(action!, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

IconData categoryIcon(String category) {
  switch (category) {
    case ExpenseCategory.rent:
      return Icons.home_rounded;
    case ExpenseCategory.groceries:
      return Icons.shopping_cart_rounded;
    case ExpenseCategory.transport:
      return Icons.directions_car_rounded;
    case ExpenseCategory.utilities:
      return Icons.bolt_rounded;
    case ExpenseCategory.shopping:
      return Icons.shopping_bag_rounded;
    case ExpenseCategory.entertainment:
      return Icons.movie_rounded;
    case ExpenseCategory.subscriptions:
      return Icons.autorenew_rounded;
    case ExpenseCategory.healthcare:
      return Icons.favorite_rounded;
    case ExpenseCategory.dining:
      return Icons.local_cafe_rounded;
    case ExpenseCategory.income:
      return Icons.south_west_rounded;
    default:
      return Icons.more_horiz_rounded;
  }
}

Color categoryColor(String category, int index) {
  if (category == ExpenseCategory.income) return NemoColors.mintDeep;
  final palette = [
    NemoColors.mintDeep,
    NemoColors.coral,
    NemoColors.sky,
    NemoColors.lavender,
    const Color(0xFFF5D06F),
    const Color(0xFF6FCF97),
  ];
  return palette[index % palette.length];
}

Future<void> showNemoSheet(BuildContext context, Widget child) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: NemoColors.cream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: child,
    ),
  );
}

void snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      backgroundColor: NemoColors.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(milliseconds: 2200),
    ));
}
