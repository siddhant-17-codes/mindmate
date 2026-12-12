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

const _o = Offset.new;

/// Every pose with a figure, by practice id.
const poseShapes = <String, PoseShape>{
  'mountain_pose': PoseShape(
    head: _o(50, 11),
    neck: _o(50, 19),
    hip: _o(50, 37),
    elbowN: _o(51, 28),
    handN: _o(52, 37),
    elbowF: _o(49, 28),
    handF: _o(48, 37),
    kneeN: _o(51, 49.5),
    footN: _o(52, 62),
    kneeF: _o(49, 49.5),
    footF: _o(48, 62),
  ),
  'child_pose': PoseShape(
    head: _o(57, 57),
    neck: _o(50, 56),
    hip: _o(32, 52),
    back: _o(41, 52.5),
    elbowN: _o(66, 59),
    handN: _o(77, 61),
    elbowF: _o(65, 58),
    handF: _o(76, 60),
    kneeN: _o(45, 61),
    footN: _o(28, 61),
    kneeF: _o(44, 60.5),
    footF: _o(27, 60.5),
  ),
  'pigeon_pose': PoseShape(
    head: _o(64, 51),
    neck: _o(57, 51),
    hip: _o(41, 52),
    elbowN: _o(58, 61),
    handN: _o(69, 61),
    elbowF: _o(57, 60.5),
    handF: _o(68, 60.5),
    kneeN: _o(53, 60),
    footN: _o(43, 61),
    kneeF: _o(29, 60),
    footF: _o(16, 61),
  ),
  'warrior_pose': PoseShape(
    head: _o(45, 14),
    neck: _o(47, 21),
    hip: _o(47, 40),
    elbowN: _o(49, 12),
    handN: _o(50, 3),
    elbowF: _o(48, 12),
    handF: _o(49, 3.5),
    kneeN: _o(59, 46),
    footN: _o(60, 62),
    kneeF: _o(35, 51),
    footF: _o(24, 62),
  ),
  'eagle_pose': PoseShape(
    head: _o(49, 14),
    neck: _o(48, 21),
    hip: _o(49, 39),
    elbowN: _o(57, 25),
    handN: _o(55, 14),
    elbowF: _o(56, 26),
    handF: _o(54, 15),
    kneeN: _o(57, 49),
    footN: _o(53, 62),
    kneeF: _o(56, 47),
    footF: _o(50, 55),
  ),
  'plank_pose': PoseShape(
    head: _o(71, 43),
    neck: _o(64, 46),
    hip: _o(44, 52),
    elbowN: _o(64.5, 54),
    handN: _o(65, 62),
    elbowF: _o(63.5, 54),
    handF: _o(64, 62),
    kneeN: _o(31, 56),
    footN: _o(18, 60),
    kneeF: _o(31, 55.5),
    footF: _o(18, 59.5),
  ),
  'cat_cow': PoseShape(
    head: _o(72, 51),
    neck: _o(66, 46),
    hip: _o(40, 46),
    back: _o(53, 37),
    elbowN: _o(66.5, 54),
    handN: _o(67, 62),
    elbowF: _o(65.5, 54),
    handF: _o(66, 62),
    kneeN: _o(40, 61),
    footN: _o(26, 61),
    kneeF: _o(39, 60.5),
    footF: _o(25, 60.5),
  ),
  'cobra': PoseShape(
    head: _o(70, 39),
    neck: _o(64, 45),
    hip: _o(46, 59),
    back: _o(54, 55),
    elbowN: _o(60, 55),
    handN: _o(67, 61),
    elbowF: _o(59, 54.5),
    handF: _o(66, 60.5),
    kneeN: _o(32, 60.5),
    footN: _o(18, 61),
    kneeF: _o(32, 60),
    footF: _o(18, 60.5),
  ),
  'bridge': PoseShape(
    head: _o(15, 57),
    neck: _o(22, 58),
    hip: _o(41, 45),
    elbowN: _o(31, 61),
    handN: _o(41, 61),
    elbowF: _o(30, 60.5),
    handF: _o(40, 60.5),
    kneeN: _o(55, 42),
    footN: _o(57, 61),
    kneeF: _o(54, 41.5),
    footF: _o(56, 60.5),
  ),
  'butterfly': PoseShape(
    head: _o(43, 31),
    neck: _o(42, 38),
    hip: _o(40, 57),
    elbowN: _o(46, 48),
    handN: _o(51, 56),
    elbowF: _o(45, 47.5),
    handF: _o(50, 55.5),
    kneeN: _o(56, 51),
    footN: _o(51, 59),
    kneeF: _o(55, 50),
    footF: _o(50, 58.5),
  ),
  'forward_fold': PoseShape(
    head: _o(61, 50),
    neck: _o(54, 49),
    hip: _o(35, 57),
    elbowN: _o(61, 55),
    handN: _o(68, 58),
    elbowF: _o(60, 54.5),
    handF: _o(67, 57.5),
    kneeN: _o(51, 60),
    footN: _o(68, 60),
    kneeF: _o(51, 59.5),
    footF: _o(68, 59.5),
  ),
  'supine_twist': PoseShape(
    head: _o(15, 57),
    neck: _o(22, 58),
    hip: _o(44, 58),
    elbowN: _o(31, 61),
    handN: _o(40, 61),
    elbowF: _o(30, 61),
    handF: _o(39, 61),
    kneeN: _o(56, 51),
    footN: _o(55, 60),
    kneeF: _o(55, 49),
    footF: _o(54, 58),
  ),
  'legs_up_wall': PoseShape(
    wall: true,
    head: _o(20, 57),
    neck: _o(27, 58),
    hip: _o(62, 58),
    elbowN: _o(37, 61),
    handN: _o(47, 61),
    elbowF: _o(36, 60.5),
    handF: _o(46, 60.5),
    kneeN: _o(64, 45),
    footN: _o(65, 32),
    kneeF: _o(63, 45),
    footF: _o(64, 32),
  ),
  'rest_pose': PoseShape(
    head: _o(16, 56),
    neck: _o(23, 58),
    hip: _o(47, 59),
    elbowN: _o(33, 60.5),
    handN: _o(43, 61),
    elbowF: _o(32, 60),
    handF: _o(42, 60.5),
    kneeN: _o(61, 60),
    footN: _o(75, 60.5),
    kneeF: _o(61, 59.5),
    footF: _o(75, 60),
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
