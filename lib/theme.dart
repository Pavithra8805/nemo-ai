import 'package:flutter/material.dart';

/// Nemo visual identity.
/// A calm, premium "money made simple" palette built around a deep forest ink,
/// a bright mint accent and a warm coral highlight.
class NemoColors {
  static const ink = Color(0xFF0F2A22);
  static const inkSoft = Color(0xFF1C4A3D);
  static const mint = Color(0xFFB7F58B);
  static const mintDeep = Color(0xFF7BD25A);
  static const cream = Color(0xFFF4F6EE);
  static const card = Color(0xFFFFFFFF);
  static const line = Color(0xFFE3E7DA);
  static const muted = Color(0xFF7C837A);
  static const coral = Color(0xFFFF9B7A);
  static const sky = Color(0xFF8FCBF2);
  static const lavender = Color(0xFFC3B6F5);
  static const surfaceAlt = Color(0xFFEDF1E4);
}

const ink = NemoColors.ink;
const mint = NemoColors.mint;
const cream = NemoColors.cream;
const muted = NemoColors.muted;
const coral = NemoColors.coral;

ThemeData nemoTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
  return base.copyWith(
    scaffoldBackgroundColor: NemoColors.cream,
    colorScheme: base.colorScheme.copyWith(
      primary: NemoColors.ink,
      secondary: NemoColors.mint,
      surface: NemoColors.card,
      onPrimary: Colors.white,
      onSecondary: NemoColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: NemoColors.cream,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: NemoColors.ink),
    ),
    textTheme: base.textTheme.apply(
      bodyColor: NemoColors.ink,
      displayColor: NemoColors.ink,
    ),
    splashFactory: InkSparkle.splashFactory,
  );
}

/// Deep, premium gradient for hero / "ink" surfaces.
const inkGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF1A4534), NemoColors.ink],
);

/// Bright accent gradient for primary actions and highlights.
const mintGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [NemoColors.mint, NemoColors.mintDeep],
);

/// Soft, layered shadow used beneath floating cards.
const nemoShadow = <BoxShadow>[
  BoxShadow(color: Color(0x140F2A22), blurRadius: 26, offset: Offset(0, 14)),
  BoxShadow(color: Color(0x080F2A22), blurRadius: 4, offset: Offset(0, 2)),
];

/// Shared rounded, soft-shadowed container used across the app.
BoxDecoration nemoCard({Color color = NemoColors.card, double radius = 22}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: NemoColors.line),
    boxShadow: nemoShadow,
  );
}

/// Gradient "ink" surface used for the hero cards (safe-to-spend, budget).
BoxDecoration nemoInkCard({double radius = 26}) {
  return BoxDecoration(
    gradient: inkGradient,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: const [
      BoxShadow(color: Color(0x380F2A22), blurRadius: 34, offset: Offset(0, 18)),
    ],
  );
}
