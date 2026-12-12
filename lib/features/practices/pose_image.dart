import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// A pose as a 3D figure (assets/poses, rendered by tools/poses/poses.py).
/// Held poses are a single picture. Movements (cat-cow, bridge, neck
/// release, side bend) are a strip of [frames] pictures that play forward
/// and back, one way per breath, blending between frames so it is smooth.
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

  static const frames = 10;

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
    final animate = _moves && widget.playing;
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
    Widget child;
    if (!_moves) {
      child = Image.asset(
        asset,
        width: s,
        height: s,
        cacheWidth: (s * dpr).clamp(48, 360).round(),
        filterQuality: FilterQuality.medium,
      );
    } else {
      final still = MediaQuery.of(context).disableAnimations;
      child = AnimatedBuilder(
        animation: _loop,
        builder: (context, _) {
          // Forward then back: 0 → 1 → 0 over one loop, eased.
          final t = _loop.value;
          var x = t < 0.5 ? t * 2 : 2 - t * 2;
          x = Curves.easeInOut.transform(x);
          final f = still ? 0.0 : x * (PoseImage.frames - 1);
          final a = f.floor().clamp(0, PoseImage.frames - 1);
          final b = (a + 1).clamp(0, PoseImage.frames - 1);
          final mix = f - a;
          return Stack(
            children: [
              _frame(asset, a, s, dpr, 1),
              if (mix > 0.01) _frame(asset, b, s, dpr, mix),
            ],
          );
        },
      );
    }
    if (widget.mirrored) {
      child = Transform.flip(flipX: true, child: child);
    }
    return ExcludeSemantics(child: SizedBox.square(dimension: s, child: child));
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
