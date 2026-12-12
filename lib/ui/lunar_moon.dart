import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A full moon drawn to look real: a softly lit sphere with darker seas,
/// a few craters, a shaded edge and a glow around it. Used where the moon
/// is the thing to watch (breathing, quiet minutes, sounds).
///
/// [glow] (0–1) brightens the halo, so the moon can "breathe".
class LunarMoon extends StatelessWidget {
  const LunarMoon({super.key, required this.size, this.glow = 0.5});

  final double size;
  final double glow;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: LunarMoonPainter(glow: glow)),
      ),
    );
  }
}

class LunarMoonPainter extends CustomPainter {
  LunarMoonPainter({required this.glow});

  final double glow;

  // Seas (the darker patches) and craters, as fractions of the radius from
  // the centre, roughly where they sit on the real near side.
  static const _seas = [
    (-0.28, -0.30, 0.30, 0.22, 0.9), // Imbrium
    (0.20, -0.22, 0.20, 0.18, 0.8), // Serenitatis
    (0.38, -0.02, 0.19, 0.16, 0.75), // Tranquillitatis
    (0.52, -0.28, 0.12, 0.10, 0.7), // Crisium
    (-0.48, 0.05, 0.24, 0.34, 0.65), // Procellarum
    (-0.20, 0.30, 0.16, 0.12, 0.55), // Nubium
    (0.30, 0.28, 0.14, 0.10, 0.5), // Fecunditatis
  ];

  static const _craters = [
    (-0.14, 0.62, 0.075), // Tycho
    (-0.38, -0.08, 0.05), // Copernicus
    (0.62, 0.30, 0.045),
    (0.05, 0.48, 0.04),
    (-0.62, -0.42, 0.04),
    (0.44, -0.55, 0.035),
    (-0.05, -0.62, 0.03),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.36;

    // Glow: two soft rings that grow with [glow].
    final g = glow.clamp(0.0, 1.0);
    canvas.drawCircle(
      c,
      r * (1.18 + 0.22 * g),
      Paint()
        ..color = const Color(0xFFB9C3FF).withValues(alpha: 0.10 + 0.14 * g)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.35),
    );
    canvas.drawCircle(
      c,
      r * 1.04,
      Paint()
        ..color = const Color(0xFFF4F1FF).withValues(alpha: 0.18 + 0.2 * g)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12),
    );

    final disc = Rect.fromCircle(center: c, radius: r);
    canvas.save();
    canvas.clipPath(Path()..addOval(disc));

    // The sphere: lit from the upper left.
    canvas.drawRect(
      disc,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          radius: 1.05,
          colors: [Color(0xFFFFFDF6), Color(0xFFEDE8F4), Color(0xFFC9C3DD)],
          stops: [0, 0.55, 1],
        ).createShader(disc),
    );

    // Seas.
    final sea = Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.06);
    for (final (dx, dy, w, h, a) in _seas) {
      sea.color = const Color(0xFF9D98B8).withValues(alpha: 0.42 * a);
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(dx * r, dy * r),
          width: w * 2 * r,
          height: h * 2 * r,
        ),
        sea,
      );
    }

    // Craters: a dark bowl with a lit rim on the side facing away from
    // the light.
    for (final (dx, dy, cr) in _craters) {
      final at = c + Offset(dx * r, dy * r);
      final rad = cr * r;
      canvas.drawCircle(
        at,
        rad,
        Paint()..color = const Color(0xFFAAA4C2).withValues(alpha: 0.55),
      );
      canvas.drawArc(
        Rect.fromCircle(center: at, radius: rad),
        -math.pi * 0.1,
        math.pi * 1.1,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, rad * 0.35)
          ..color = const Color(0xFFFFFDF6).withValues(alpha: 0.7),
      );
    }
    // Tycho's bright rays, very faint.
    final tycho = c + Offset(-0.14 * r, 0.62 * r);
    final ray = Paint()
      ..strokeWidth = math.max(0.6, r * 0.012)
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.16);
    for (var i = 0; i < 9; i++) {
      final a = i * math.pi * 2 / 9 + 0.3;
      canvas.drawLine(
        tycho,
        tycho + Offset(math.cos(a), math.sin(a)) * r * 0.55,
        ray,
      );
    }

    // Darker towards the edge (limb darkening), most on the lower right.
    canvas.drawRect(
      disc,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.3),
          radius: 1.0,
          colors: [Color(0x00000000), Color(0x00000000), Color(0x553A3560)],
          stops: [0, 0.7, 1],
        ).createShader(disc),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(LunarMoonPainter old) => old.glow != glow;
}
