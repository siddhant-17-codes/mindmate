import 'package:flutter/material.dart';

import '../../app/theme/mm_colors.dart';

/// One yoga pose as a simple side-view figure. Points are in a 100 x 70
/// box with the floor at y = 62. "Near" limbs are the ones on the viewer's
/// side; "far" ones are drawn fainter behind the body.
class PoseShape {
  const PoseShape({
    required this.head,
    required this.neck,
    required this.hip,
    required this.elbowN,
    required this.handN,
    required this.elbowF,
    required this.handF,
    required this.kneeN,
    required this.footN,
    required this.kneeF,
    required this.footF,
    this.back,
    this.wall = false,
  });

  final Offset head, neck, hip;
  final Offset elbowN, handN, elbowF, handF;
  final Offset kneeN, footN, kneeF, footF;

  /// A point the back curves through (cat), when it is not straight.
  final Offset? back;

  /// Draw a wall on the right (legs up the wall).
  final bool wall;
}


/// Every pose with a figure, by practice id.
const poseShapes = <String, PoseShape>{
  'mountain_pose': PoseShape(
    head: Offset(50, 11),
    neck: Offset(50, 19),
    hip: Offset(50, 37),
    elbowN: Offset(51, 28),
    handN: Offset(52, 37),
    elbowF: Offset(49, 28),
    handF: Offset(48, 37),
    kneeN: Offset(51, 49.5),
    footN: Offset(52, 62),
    kneeF: Offset(49, 49.5),
    footF: Offset(48, 62),
  ),
  'child_pose': PoseShape(
    head: Offset(57, 57),
    neck: Offset(50, 56),
    hip: Offset(32, 52),
    back: Offset(41, 52.5),
    elbowN: Offset(66, 59),
    handN: Offset(77, 61),
    elbowF: Offset(65, 58),
    handF: Offset(76, 60),
    kneeN: Offset(45, 61),
    footN: Offset(28, 61),
    kneeF: Offset(44, 60.5),
    footF: Offset(27, 60.5),
  ),
  'pigeon_pose': PoseShape(
    head: Offset(64, 51),
    neck: Offset(57, 51),
    hip: Offset(41, 52),
    elbowN: Offset(58, 61),
    handN: Offset(69, 61),
    elbowF: Offset(57, 60.5),
    handF: Offset(68, 60.5),
    kneeN: Offset(53, 60),
    footN: Offset(43, 61),
    kneeF: Offset(29, 60),
    footF: Offset(16, 61),
  ),
  'warrior_pose': PoseShape(
    head: Offset(45, 14),
    neck: Offset(47, 21),
    hip: Offset(47, 40),
    elbowN: Offset(49, 12),
    handN: Offset(50, 3),
    elbowF: Offset(48, 12),
    handF: Offset(49, 3.5),
    kneeN: Offset(59, 46),
    footN: Offset(60, 62),
    kneeF: Offset(35, 51),
    footF: Offset(24, 62),
  ),
  'eagle_pose': PoseShape(
    head: Offset(49, 14),
    neck: Offset(48, 21),
    hip: Offset(49, 39),
    elbowN: Offset(57, 25),
    handN: Offset(55, 14),
    elbowF: Offset(56, 26),
    handF: Offset(54, 15),
    kneeN: Offset(57, 49),
    footN: Offset(53, 62),
    kneeF: Offset(56, 47),
    footF: Offset(50, 55),
  ),
  'plank_pose': PoseShape(
    head: Offset(71, 43),
    neck: Offset(64, 46),
    hip: Offset(44, 52),
    elbowN: Offset(64.5, 54),
    handN: Offset(65, 62),
    elbowF: Offset(63.5, 54),
    handF: Offset(64, 62),
    kneeN: Offset(31, 56),
    footN: Offset(18, 60),
    kneeF: Offset(31, 55.5),
    footF: Offset(18, 59.5),
  ),
  'cat_cow': PoseShape(
    head: Offset(72, 51),
    neck: Offset(66, 46),
    hip: Offset(40, 46),
    back: Offset(53, 37),
    elbowN: Offset(66.5, 54),
    handN: Offset(67, 62),
    elbowF: Offset(65.5, 54),
    handF: Offset(66, 62),
    kneeN: Offset(40, 61),
    footN: Offset(26, 61),
    kneeF: Offset(39, 60.5),
    footF: Offset(25, 60.5),
  ),
  'cobra': PoseShape(
    head: Offset(70, 39),
    neck: Offset(64, 45),
    hip: Offset(46, 59),
    back: Offset(54, 55),
    elbowN: Offset(60, 55),
    handN: Offset(67, 61),
    elbowF: Offset(59, 54.5),
    handF: Offset(66, 60.5),
    kneeN: Offset(32, 60.5),
    footN: Offset(18, 61),
    kneeF: Offset(32, 60),
    footF: Offset(18, 60.5),
  ),
  'bridge': PoseShape(
    head: Offset(15, 57),
    neck: Offset(22, 58),
    hip: Offset(41, 45),
    elbowN: Offset(31, 61),
    handN: Offset(41, 61),
    elbowF: Offset(30, 60.5),
    handF: Offset(40, 60.5),
    kneeN: Offset(55, 42),
    footN: Offset(57, 61),
    kneeF: Offset(54, 41.5),
    footF: Offset(56, 60.5),
  ),
  'butterfly': PoseShape(
    head: Offset(43, 31),
    neck: Offset(42, 38),
    hip: Offset(40, 57),
    elbowN: Offset(46, 48),
    handN: Offset(51, 56),
    elbowF: Offset(45, 47.5),
    handF: Offset(50, 55.5),
    kneeN: Offset(56, 51),
    footN: Offset(51, 59),
    kneeF: Offset(55, 50),
    footF: Offset(50, 58.5),
  ),
  'forward_fold': PoseShape(
    head: Offset(61, 50),
    neck: Offset(54, 49),
    hip: Offset(35, 57),
    elbowN: Offset(61, 55),
    handN: Offset(68, 58),
    elbowF: Offset(60, 54.5),
    handF: Offset(67, 57.5),
    kneeN: Offset(51, 60),
    footN: Offset(68, 60),
    kneeF: Offset(51, 59.5),
    footF: Offset(68, 59.5),
  ),
  'supine_twist': PoseShape(
    head: Offset(15, 57),
    neck: Offset(22, 58),
    hip: Offset(44, 58),
    elbowN: Offset(31, 61),
    handN: Offset(40, 61),
    elbowF: Offset(30, 61),
    handF: Offset(39, 61),
    kneeN: Offset(56, 51),
    footN: Offset(55, 60),
    kneeF: Offset(55, 49),
    footF: Offset(54, 58),
  ),
  'legs_up_wall': PoseShape(
    wall: true,
    head: Offset(20, 57),
    neck: Offset(27, 58),
    hip: Offset(62, 58),
    elbowN: Offset(37, 61),
    handN: Offset(47, 61),
    elbowF: Offset(36, 60.5),
    handF: Offset(46, 60.5),
    kneeN: Offset(64, 45),
    footN: Offset(65, 32),
    kneeF: Offset(63, 45),
    footF: Offset(64, 32),
  ),
  'rest_pose': PoseShape(
    head: Offset(16, 56),
    neck: Offset(23, 58),
    hip: Offset(47, 59),
    elbowN: Offset(33, 60.5),
    handN: Offset(43, 61),
    elbowF: Offset(32, 60),
    handF: Offset(42, 60.5),
    kneeN: Offset(61, 60),
    footN: Offset(75, 60.5),
    kneeF: Offset(61, 59.5),
    footF: Offset(75, 60),
  ),
};

/// A pose figure on its mat. Nothing is drawn for an unknown [pose].
class PoseFigure extends StatelessWidget {
  const PoseFigure({super.key, required this.pose, this.color});

  final String pose;

  /// The figure's colour; the theme's moon colour if null.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final shape = poseShapes[pose];
    if (shape == null) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 100 / 70,
        child: CustomPaint(
          painter: PoseFigurePainter(
            shape,
            figure: color ?? c.moonLit,
            mat: c.line,
          ),
        ),
      ),
    );
  }
}

class PoseFigurePainter extends CustomPainter {
  PoseFigurePainter(this.s, {required this.figure, required this.mat});

  final PoseShape s;
  final Color figure;
  final Color mat;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 100;
    Offset p(Offset o) => Offset(o.dx * k, o.dy * k);
    final w = 4.4 * k;

    // The mat, and the wall when there is one.
    final matPaint = Paint()
      ..color = mat
      ..strokeWidth = 2.2 * k
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(p(const Offset(8, 64.5)), p(const Offset(92, 64.5)), matPaint);
    if (s.wall) {
      canvas.drawLine(p(const Offset(69, 8)), p(const Offset(69, 63)), matPaint);
    }

    Paint limb(double alpha) => Paint()
      ..color = figure.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void chain(List<Offset> pts, Paint paint) {
      final path = Path()..moveTo(p(pts.first).dx, p(pts.first).dy);
      for (final o in pts.skip(1)) {
        path.lineTo(p(o).dx, p(o).dy);
      }
      canvas.drawPath(path, paint);
    }

    // Far side first, faint.
    final far = limb(0.38);
    chain([s.hip, s.kneeF, s.footF], far);
    chain([s.neck, s.elbowF, s.handF], far);

    // Body.
    final body = limb(1)..strokeWidth = w * 1.25;
    final spine = Path()..moveTo(p(s.neck).dx, p(s.neck).dy);
    final back = s.back;
    if (back == null) {
      spine.lineTo(p(s.hip).dx, p(s.hip).dy);
    } else {
      // Curve through [back]: the control point that makes it pass there.
      final ctrl = back * 2 - (s.neck + s.hip) / 2;
      spine.quadraticBezierTo(p(ctrl).dx, p(ctrl).dy, p(s.hip).dx, p(s.hip).dy);
    }
    canvas.drawPath(spine, body);

    // Near side.
    final near = limb(1);
    chain([s.hip, s.kneeN, s.footN], near);
    chain([s.neck, s.elbowN, s.handN], near);

    // Head.
    canvas.drawCircle(p(s.head), 4.6 * k, Paint()..color = figure);
  }

  @override
  bool shouldRepaint(PoseFigurePainter old) =>
      old.s != s || old.figure != figure || old.mat != mat;
}
