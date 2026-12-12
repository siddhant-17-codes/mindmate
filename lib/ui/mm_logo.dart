import 'package:flutter/material.dart';

import '../app/theme/mm_colors.dart';

/// The MindMate mark: a half-risen moon in the valley of a mountain "M".
class MmLogo extends StatelessWidget {
  const MmLogo({super.key, this.size = 64, this.colors});

  final double size;

  /// Defaults to the current theme's colours.
  final MmColors? colors;

  @override
  Widget build(BuildContext context) {
    final c = colors ?? MmColors.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: MmLogoPainter(c), size: Size.square(size)),
    );
  }
}

/// The mark with the product name beside it.
class MmBrand extends StatelessWidget {
  const MmBrand({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MmLogo(size: size),
        SizedBox(width: size * 0.28),
        Text(
          'MindMate',
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w800,
            fontSize: size * 0.62,
            letterSpacing: -0.3,
            color: c.text,
          ),
        ),
      ],
    );
  }
}

class MmLogoPainter extends CustomPainter {
  MmLogoPainter(this.c);

  final MmColors c;

  static Path front() => Path()
    ..moveTo(3, 56)
    ..lineTo(17.4, 24.8)
    ..quadraticBezierTo(19.6, 20.4, 21.8, 24.8)
    ..lineTo(32, 44.5)
    ..lineTo(40.6, 30.8)
    ..quadraticBezierTo(42.6, 27.6, 44.6, 30.8)
    ..lineTo(61, 56)
    ..close();

  static Path back() => Path()
    ..moveTo(2, 56)
    ..lineTo(11, 40)
    ..quadraticBezierTo(13, 37, 15, 39.5)
    ..lineTo(21, 46)
    ..lineTo(27, 40)
    ..lineTo(32, 44)
    ..lineTo(41, 33)
    ..quadraticBezierTo(43, 30.6, 45, 33)
    ..lineTo(53, 41)
    ..quadraticBezierTo(55, 39, 57, 41)
    ..lineTo(62, 46)
    ..lineTo(62, 56)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    const moonCenter = Offset(32, 22.5);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawCircle(
      moonCenter,
      17.5,
      ring..color = c.ring.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      moonCenter,
      13.8,
      ring..color = c.ring.withValues(alpha: 0.5),
    );

    canvas.drawCircle(moonCenter, 9.2, Paint()..color = c.moon);
    final rim = c.moonRim;
    if (rim != null) {
      canvas.drawCircle(
        moonCenter,
        9.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = rim,
      );
    }

    canvas.drawPath(back(), Paint()..color = c.text.withValues(alpha: 0.32));
    canvas.drawPath(front(), Paint()..color = c.text);
    canvas.restore();
  }

  @override
  bool shouldRepaint(MmLogoPainter old) => old.c != c;
}
