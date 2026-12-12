import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/mm_colors.dart';
import 'sound_player.dart';

/// "4:05".
String clockText(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// A row of choices where one is picked: pace, minutes, a sound.
class OptionRow<T> extends StatelessWidget {
  const OptionRow({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;

  /// Value and its label.
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.3,
            color: c.faint,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (v, text) in options)
              Semantics(
                button: true,
                selected: v == value,
                child: Material(
                  color: v == value ? c.button : c.surface2,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onChanged(v),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: v == value ? c.onButton : c.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Background sound choices for a guided practice: none or one of
/// [backgroundSounds].
class SoundOption extends StatelessWidget {
  const SoundOption({super.key, required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return OptionRow<String?>(
      label: 'Sound',
      options: [
        (null, 'None'),
        for (final e in backgroundSounds.entries) (e.key, e.value),
      ],
      value: value,
      onChanged: onChanged,
    );
  }
}

/// A thin ring that empties as time runs out, with [child] inside.
class CountdownRing extends StatelessWidget {
  const CountdownRing({
    super.key,
    required this.progress,
    required this.size,
    required this.child,
  });

  /// 0 at the start, 1 when done.
  final double progress;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(progress, c.ring, c.line),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.color, this.track);

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final ring = rect.deflate(4);
    canvas.drawArc(
      ring,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = track,
    );
    canvas.drawArc(
      ring,
      -math.pi / 2,
      math.pi * 2 * (1 - progress.clamp(0, 1)),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

/// Pause/Resume and Finish, side by side.
class SessionControls extends StatelessWidget {
  const SessionControls({
    super.key,
    required this.paused,
    required this.onPause,
    required this.onFinish,
    this.onSkip,
  });

  final bool paused;
  final VoidCallback onPause;
  final VoidCallback onFinish;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    Widget round(IconData icon, String label, VoidCallback onTap, bool main) {
      // The label is part of the button too.
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: main ? c.button : c.surface2,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox.square(
                dimension: main ? 64 : 52,
                child: Icon(
                  icon,
                  color: main ? c.onButton : c.text,
                  size: main ? 30 : 24,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
        ],
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        round(Icons.stop_rounded, 'Finish', onFinish, false),
        round(
          paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
          paused ? 'Resume' : 'Pause',
          onPause,
          true,
        ),
        if (onSkip != null)
          round(Icons.skip_next_rounded, 'Next', onSkip!, false)
        else
          const SizedBox(width: 52),
      ],
    );
  }
}
