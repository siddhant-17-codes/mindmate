import 'package:flutter/material.dart';

/// The colour set of one MindMate theme (Night or Day).
@immutable
class MmColors extends ThemeExtension<MmColors> {
  const MmColors({
    required this.ground,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.text,
    required this.muted,
    required this.faint,
    required this.button,
    required this.onButton,
    required this.accent,
    required this.help,
    required this.onHelp,
    required this.googleRing,
    required this.skyTop,
    required this.skyBottom,
    required this.glow,
    required this.moon,
    required this.moonRim,
    required this.moonLit,
    required this.ring,
    required this.shadow,
  });

  final Color ground;
  final Color surface;
  final Color surface2;
  final Color line;
  final Color text;
  final Color muted;
  final Color faint;
  final Color button;
  final Color onButton;
  final Color accent;
  final Color help;
  final Color onHelp;
  final Color googleRing;
  final Color skyTop;
  final Color skyBottom;
  final Color glow;
  final Color moon;
  final Color? moonRim;
  final Color moonLit;
  final Color ring;

  /// Card lift; empty in Night, where cards use a border instead.
  final List<BoxShadow> shadow;

  static const night = MmColors(
    ground: Color(0xFF0E0F22),
    surface: Color(0xFF17182F),
    surface2: Color(0xFF1F2140),
    line: Color(0xFF2A2C52),
    text: Color(0xFFF1F0FA),
    muted: Color(0xFFA3A6C8),
    faint: Color(0xFF8084AC),
    button: Color(0xFFF1EFFF),
    onButton: Color(0xFF0E0F22),
    accent: Color(0xFF9DB1FF),
    help: Color(0xFFFFC857),
    onHelp: Color(0xFF1C1405),
    googleRing: Color(0xFF3E4174),
    skyTop: Color(0xFF1B1D45),
    skyBottom: Color(0xFF0E0F22),
    glow: Color(0x339DB1FF),
    moon: Color(0xFFEEEBFF),
    moonRim: null,
    moonLit: Color(0xFFEEEBFF),
    ring: Color(0xFF9DB1FF),
    shadow: [],
  );

  static const day = MmColors(
    ground: Color(0xFFF3F1FA),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEEEBFA),
    line: Color(0xFFE4E2F2),
    text: Color(0xFF15162E),
    muted: Color(0xFF5A5D82),
    faint: Color(0xFF6E7196),
    button: Color(0xFF1C1D45),
    onButton: Color(0xFFFFFFFF),
    accent: Color(0xFF4C5FD5),
    help: Color(0xFFFFC857),
    onHelp: Color(0xFF1C1405),
    googleRing: Color(0xFFC9C6E2),
    skyTop: Color(0xFFD6D2F3),
    skyBottom: Color(0xFFFCD6BE),
    glow: Color(0x8CFFAA6E),
    moon: Color(0xFFFFFFFF),
    moonRim: Color(0xFF6E63D9),
    moonLit: Color(0xFF6E63D9),
    ring: Color(0xFF4C5FD5),
    shadow: [
      BoxShadow(color: Color(0x0D1C1D45), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x1A4C46A0), blurRadius: 28, offset: Offset(0, 12)),
    ],
  );

  /// The colours of the nearest MindMate theme; Night if none is set.
  static MmColors of(BuildContext context) =>
      Theme.of(context).extension<MmColors>() ?? night;

  @override
  MmColors copyWith() => this;

  @override
  MmColors lerp(ThemeExtension<MmColors>? other, double t) =>
      other is MmColors && t >= 0.5 ? other : this;
}
