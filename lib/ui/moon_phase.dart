import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme/mm_colors.dart';

/// A mood shown as a moon phase.
///
/// [level] 1 (heavy, new moon) to 5 (bright, full moon); 0 is a missed day,
/// drawn as a dashed ring.
class MoonPhase extends StatelessWidget {
  const MoonPhase({super.key, required this.level, this.size = 28})
    : assert(level >= 0 && level <= 5);

  final int level;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Semantics(
      label: level == 0 ? 'No check-in' : 'Mood $level of 5',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: MoonPhasePainter(level, c)),
      ),
    );
  }
}

class MoonPhasePainter extends CustomPainter {
  MoonPhasePainter(this.level, this.c);

  final int level;
  final MmColors c;

  /// Lit fraction for each level: 1 new … 5 full.
  static double litFor(int level) => (level - 1) / 4;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 - 1;
    final center = size.center(Offset.zero);

    if (level == 0) {
      _dashedCircle(canvas, center, r);
      return;
    }

    canvas.drawCircle(center, r, Paint()..color = c.surface2);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = c.line,
    );

    final p = litFor(level);
    if (p <= 0) return;
    final lit = Paint()..color = c.moonLit;
    if (p >= 1) {
      canvas.drawCircle(center, r, lit);
      return;
    }

    // Right half lit, with an elliptical terminator.
    final top = center.translate(0, -r);
    final bottom = center.translate(0, r);
    final rx = r * (1 - 2 * p).abs();
    final path = Path()
      ..moveTo(top.dx, top.dy)
      ..arcToPoint(bottom, radius: Radius.circular(r))
      ..arcToPoint(
        top,
        radius: Radius.elliptical(math.max(rx, 0.01), r),
        clockwise: p > 0.5,
      )
      ..close();
    canvas.drawPath(path, lit);
  }

  void _dashedCircle(Canvas canvas, Offset center, double r) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = c.faint;
    const dashes = 12;
    const sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        i * sweep,
        sweep * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(MoonPhasePainter old) => old.level != level || old.c != c;
}
