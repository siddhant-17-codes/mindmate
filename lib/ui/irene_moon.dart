import 'package:flutter/material.dart';

/// Irene, drawn as a full moon with a soft halo and a calm face.
class IreneMoon extends StatelessWidget {
  const IreneMoon({super.key, this.size = 56, this.listening = false});

  final double size;

  /// Open eyes while listening; closed, resting eyes otherwise.
  final bool listening;

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return Semantics(
      label: 'Irene',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: IreneMoonPainter(light, listening)),
      ),
    );
  }
}

class IreneMoonPainter extends CustomPainter {
  IreneMoonPainter(this.light, this.listening);

  final bool light;
  final bool listening;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 120 x 120 grid, then scaled.
    final s = size.shortestSide / 120;
    canvas.save();
    canvas.scale(s);
    const center = Offset(60, 60);
    final halo = light ? const Color(0xFF7B6FE0) : const Color(0xFFC8C2FF);

    canvas.drawCircle(
      center,
      58,
      Paint()
        ..shader = RadialGradient(
          colors: [
            halo.withValues(alpha: 0.5),
            halo.withValues(alpha: 0.5),
            halo.withValues(alpha: 0),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromCircle(center: center, radius: 58)),
    );
    canvas.drawCircle(
      center,
      44,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = halo.withValues(alpha: 0.35),
    );

    final disk = Rect.fromCircle(center: center, radius: 34);
    canvas.drawCircle(
      center,
      34,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.6, -0.8),
          end: Alignment(0.6, 0.9),
          colors: [Color(0xFFFFFFFF), Color(0xFFD9D5FB)],
        ).createShader(disk),
    );
    canvas.drawCircle(
      center,
      34,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = light ? const Color(0xFFCFCAF3) : const Color(0xFFFFFFFF),
    );

    final crater = Paint()..color = const Color(0x55C9C4F2);
    canvas.drawCircle(const Offset(74, 44), 5, crater);
    canvas.drawCircle(const Offset(45, 78), 3.5, crater);
    canvas.drawCircle(const Offset(80, 74), 2.5, crater);

    const ink = Color(0xFF2A2560);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2
      ..color = ink;
    if (listening) {
      final dot = Paint()..color = ink;
      canvas.drawCircle(const Offset(51, 60), 2.6, dot);
      canvas.drawCircle(const Offset(69, 60), 2.6, dot);
    } else {
      for (final x in [47.5, 65.5]) {
        canvas.drawPath(
          Path()
            ..moveTo(x, 60.5)
            ..quadraticBezierTo(x + 3.5, 63.5, x + 7, 60.5),
          line,
        );
      }
    }
    canvas.drawPath(
      Path()
        ..moveTo(56.5, 69.5)
        ..quadraticBezierTo(60, 71.9, 63.5, 69.5),
      line..strokeWidth = 2,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(IreneMoonPainter old) =>
      old.light != light || old.listening != listening;
}
