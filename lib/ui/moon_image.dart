import 'package:flutter/material.dart';

/// The moon (assets/images/moon.png) with a soft glow around it. Used
/// where the moon is the thing to watch: breathing, quiet minutes, covers.
///
/// [glow] (0–1) brightens the halo, so the moon can "breathe". [turn]
/// rotates it a little, for a slow drift.
class MoonImage extends StatelessWidget {
  const MoonImage({
    super.key,
    required this.size,
    this.glow = 0.5,
    this.turn = 0,
  });

  static const asset = 'assets/images/moon.png';

  final double size;
  final double glow;
  final double turn;

  static int _bucket(double px) {
    for (final b in const [128, 256, 512]) {
      if (px <= b) return b;
    }
    return 1024;
  }

  @override
  Widget build(BuildContext context) {
    final g = glow.clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFDCE3FF).withValues(alpha: 0.10 + 0.22 * g),
                blurRadius: size * (0.12 + 0.22 * g),
                spreadRadius: size * 0.02 * g,
              ),
              BoxShadow(
                color: const Color(0xFF9AA8FF).withValues(alpha: 0.06 + 0.12 * g),
                blurRadius: size * (0.35 + 0.3 * g),
                spreadRadius: size * 0.06,
              ),
            ],
          ),
          child: Transform.rotate(
            angle: turn,
            child: Image.asset(
              asset,
              width: size,
              height: size,
              filterQuality: FilterQuality.medium,
              // A fixed set of sizes, so a moon that grows and shrinks keeps
              // one decoded picture instead of loading a new one each frame.
              cacheWidth: _bucket(size * MediaQuery.devicePixelRatioOf(context)),
            ),
          ),
        ),
      ),
    );
  }
}
