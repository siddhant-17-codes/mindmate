import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/mm_colors.dart';
import '../../app/theme/mm_theme.dart';
import '../../ui/irene_moon.dart';

/// The tabs of the main screen, in dock order (Irene sits in the middle).
enum DockTab { today, pattern, practices, me }

/// The open tab. Screens can switch tabs (Today's "See why" opens Pattern).
/// Reset when the main screen closes, so the next sign-in starts on Today.
final shellTabProvider = StateProvider.autoDispose<DockTab>(
  (ref) => DockTab.today,
);

/// The floating dock: four tabs, with Irene's moon resting in a bowl cut into
/// the middle of the bar. No sliding shapes and no vibration: the open tab is
/// shown by a filled icon, the accent colour and a soft glow.
class Dock extends StatelessWidget {
  const Dock({
    super.key,
    required this.current,
    required this.onTab,
    required this.onIrene,
    this.badges = const {},
  });

  final DockTab current;
  final ValueChanged<DockTab> onTab;
  final VoidCallback onIrene;

  /// Tabs with a small dot: something is waiting there (today's check-in).
  final Set<DockTab> badges;

  static const height = 108.0;
  static const _barHeight = 62.0;
  static const _barBottom = 12.0;
  static const _moon = 66.0;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final night = c.shadow.isEmpty;
    final dock = night ? const Color(0xFF191A36) : c.surface;

    Widget tab(DockTab t, IconData off, IconData on, String label) {
      final active = t == current;
      final tone = active ? c.accent : c.faint;
      return Semantics(
        selected: active,
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: () => onTab(t),
          radius: 34,
          child: SizedBox(
            height: _barHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 44,
                  height: 30,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      AnimatedOpacity(
                        opacity: active ? 1 : 0,
                        duration: const Duration(milliseconds: 260),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                c.accent.withValues(alpha: night ? 0.34 : 0.26),
                                c.accent.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      AnimatedScale(
                        scale: active ? 1.1 : 1,
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutBack,
                        child: Icon(active ? on : off, size: 24, color: tone),
                      ),
                      if (badges.contains(t) && !active)
                        Positioned(
                          top: 1,
                          right: 4,
                          child: Container(
                            key: Key('dock-badge-${t.name}'),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: c.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: dock, width: 1.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontFamily: MmTheme.sans,
                    fontSize: 10.5,
                    letterSpacing: 0.2,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: tone,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 14,
            right: 14,
            bottom: _barBottom,
            height: _barHeight,
            child: CustomPaint(
              painter: _DockPainter(
                fill: dock,
                line: c.line,
                shadow: night
                    ? const Color(0x80000000)
                    : const Color(0x261C1D45),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Row(
                  children: [
                    Expanded(
                      child: tab(
                        DockTab.today,
                        Icons.wb_sunny_outlined,
                        Icons.wb_sunny,
                        'Today',
                      ),
                    ),
                    Expanded(
                      child: tab(
                        DockTab.pattern,
                        Icons.insights_outlined,
                        Icons.insights,
                        'Pattern',
                      ),
                    ),
                    const Expanded(child: SizedBox()),
                    Expanded(
                      child: tab(
                        DockTab.practices,
                        Icons.spa_outlined,
                        Icons.spa,
                        'Practices',
                      ),
                    ),
                    Expanded(
                      child: tab(
                        DockTab.me,
                        Icons.person_outline,
                        Icons.person,
                        'Me',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: height - _barBottom - _barHeight - _moon / 2,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
                button: true,
                label: 'Talk to Irene',
                excludeSemantics: true,
                child: _Press(
                  onTap: onIrene,
                  child: Container(
                    width: _moon,
                    height: _moon,
                    decoration: BoxDecoration(
                      color: dock,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.line),
                      boxShadow: [
                        BoxShadow(
                          color: c.accent.withValues(alpha: night ? 0.30 : 0.22),
                          blurRadius: 26,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const IreneMoon(size: 60),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The bar: a capsule with a smooth bowl cut into the top edge for the moon.
class _DockPainter extends CustomPainter {
  const _DockPainter({
    required this.fill,
    required this.line,
    required this.shadow,
  });

  final Color fill;
  final Color line;
  final Color shadow;

  static const _bowlHalf = 50.0;
  static const _bowlDepth = 39.0;

  Path _path(Size size) {
    final r = size.height / 2;
    final cx = size.width / 2;
    return Path()
      ..moveTo(r, 0)
      ..lineTo(cx - _bowlHalf, 0)
      ..cubicTo(
        cx - _bowlHalf + 17,
        0,
        cx - 38,
        _bowlDepth,
        cx,
        _bowlDepth,
      )
      ..cubicTo(
        cx + 38,
        _bowlDepth,
        cx + _bowlHalf - 17,
        0,
        cx + _bowlHalf,
        0,
      )
      ..lineTo(size.width - r, 0)
      ..arcToPoint(
        Offset(size.width - r, size.height),
        radius: Radius.circular(r),
      )
      ..lineTo(r, size.height)
      ..arcToPoint(Offset(r, 0), radius: Radius.circular(r))
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _path(size);
    canvas.drawPath(
      path.shift(const Offset(0, 12)),
      Paint()
        ..color = shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
    );
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_DockPainter old) =>
      old.fill != fill || old.line != line || old.shadow != shadow;
}

/// Shrinks a little under the finger, so the moon feels pressable.
class _Press extends StatefulWidget {
  const _Press({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.92 : 1,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );
  }
}
