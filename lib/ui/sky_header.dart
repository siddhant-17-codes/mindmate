import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme/mm_colors.dart';

/// The sky band at the top of main screens: a gradient with thin contour
/// lines, stars at night and a low sun glow by day.
class SkyHeader extends StatelessWidget {
  const SkyHeader({
    super.key,
    required this.child,
    this.height,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 24),
  });

  final Widget child;
  final double? height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.skyTop, c.skyBottom],
        ),
      ),
      child: CustomPaint(
        painter: SkyPainter(c, night: c.shadow.isEmpty),
        child: SafeArea(
          bottom: false,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class SkyPainter extends CustomPainter {
  SkyPainter(this.c, {required this.night});

  final MmColors c;
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final glow = Paint()
      ..shader = RadialGradient(colors: [c.glow, c.glow.withValues(alpha: 0)])
          .createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.82, size.height),
              radius: size.width * 0.6,
            ),
          );
    canvas.drawRect(Offset.zero & size, glow);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = c.text.withValues(alpha: night ? 0.07 : 0.09);
    for (var i = 0; i < 5; i++) {
      final base = size.height * (0.45 + i * 0.13);
      final path = Path()..moveTo(0, base);
      for (double x = 0; x <= size.width; x += 8) {
        final y =
            base +
            math.sin(x / size.width * math.pi * 2 + i * 0.9) * (6 + i * 2);
        path.lineTo(x, y);
      }
      canvas.drawPath(path, line);
    }

    if (night) {
      final star = Paint()..color = c.text.withValues(alpha: 0.55);
      final rnd = math.Random(7);
      for (var i = 0; i < 18; i++) {
        canvas.drawCircle(
          Offset(
            rnd.nextDouble() * size.width,
            rnd.nextDouble() * size.height * 0.6,
          ),
          rnd.nextDouble() * 0.9 + 0.3,
          star,
        );
      }
    }
  }

  @override
  bool shouldRepaint(SkyPainter old) => old.c != c || old.night != night;
}
