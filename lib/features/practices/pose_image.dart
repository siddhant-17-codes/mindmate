import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// A pose as a 3D mannequin in motion (assets/poses, rendered by
/// tools/poses/blender_poses.py). Each is a strip of [frames] pictures,
/// blended so it plays smoothly. A held pose moves into the pose, holds it,
/// and comes back out; a movement (cat-cow) goes between its two ends, one
/// way per breath. Stopped, it shows the pose itself (the last frame).
class PoseImage extends StatefulWidget {
  const PoseImage({
    super.key,
    required this.pose,
    required this.size,
    this.playing = true,
    this.secondsPerWay = 4,
    this.mirrored = false,
  });

  /// The practice id.
  final String pose;
  final double size;

  /// Movements play while true; otherwise they rest on the first frame.
  final bool playing;

  /// One way of a movement (e.g. cat to cow), about one breath.
  final double secondsPerWay;

  /// For the left side of a two-sided pose.
  final bool mirrored;

  static const frames = 8;

  static String assetFor(String pose) => 'assets/poses/$pose.webp';

  @override
  State<PoseImage> createState() => _PoseImageState();
}

class _PoseImageState extends State<PoseImage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: (widget.secondsPerWay * 2000).round(),
    ),
  );

  bool get _moves => practiceById(widget.pose)?.moves ?? false;

  bool get _known => practiceById(widget.pose) != null;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(PoseImage old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animate = _known && widget.playing;
    if (animate && !_loop.isAnimating) {
      _loop.repeat();
    } else if (!animate && _loop.isAnimating) {
      _loop.stop();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final asset = PoseImage.assetFor(widget.pose);
    final still = MediaQuery.of(context).disableAnimations;
    const last = PoseImage.frames - 1;
    final Widget child = AnimatedBuilder(
      animation: _loop,
      builder: (context, _) {
        double f;
        if (still || !_loop.isAnimating) {
          f = last.toDouble();
        } else {
          final t = _loop.value;
          double x;
          if (_moves) {
            // Forward then back, one way per breath.
            x = t < 0.5 ? t * 2 : 2 - t * 2;
          } else {
            // Into the pose, hold it, back out.
            x = t < 0.35
                ? t / 0.35
                : t < 0.65
                ? 1.0
                : (1 - t) / 0.35;
          }
          f = Curves.easeInOut.transform(x.clamp(0.0, 1.0)) * last;
        }
        final a = f.floor().clamp(0, last);
        final b = (a + 1).clamp(0, last);
        final mix = f - a;
        return Stack(
          children: [
            _frame(asset, a, s, dpr, 1),
            if (mix > 0.01) _frame(asset, b, s, dpr, mix),
          ],
        );
      },
    );
    Widget out = child;
    if (widget.mirrored) {
      out = Transform.flip(flipX: true, child: out);
    }
    return ExcludeSemantics(child: SizedBox.square(dimension: s, child: out));
  }

  Widget _frame(String asset, int i, double s, double dpr, double opacity) {
    return Opacity(
      opacity: opacity,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: s * PoseImage.frames,
          maxWidth: s * PoseImage.frames,
          minHeight: s,
          maxHeight: s,
          child: Transform.translate(
            offset: Offset(-i * s, 0),
            child: Image.asset(
              asset,
              width: s * PoseImage.frames,
              height: s,
              cacheWidth: (s * dpr * PoseImage.frames)
                  .clamp(48, 360.0 * PoseImage.frames)
                  .round(),
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
            ),
          ),
        ),
      ),
    );
  }
}
