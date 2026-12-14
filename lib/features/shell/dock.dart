import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/irene_moon.dart';

/// The tabs of the main screen, in dock order (Irene sits in the middle).
enum DockTab { today, pattern, practices, me }

/// The open tab. Screens can switch tabs (Today's "See why" opens Pattern).
/// Reset when the main screen closes, so the next sign-in starts on Today.
final shellTabProvider = StateProvider.autoDispose<DockTab>(
  (ref) => DockTab.today,
);

/// The floating dock: four tabs with Irene's moon raised in the centre.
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

  static const height = 100.0;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final night = c.shadow.isEmpty;
    final dock = night ? const Color(0xFF191A36) : c.surface;

    Widget tab(DockTab t, IconData off, IconData on, String label) {
      final active = t == current;
      return Semantics(
        selected: active,
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: () {
            if (!active) HapticFeedback.selectionClick();
            onTab(t);
          },
          radius: 34,
          child: SizedBox(
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 30,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      AnimatedScale(
                        scale: active ? 1.08 : 1,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          active ? on : off,
                          size: 24,
                          color: active ? c.text : c.faint,
                        ),
                      ),
                      if (badges.contains(t) && !active)
                        Positioned(
                          top: 2,
                          right: -7,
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
                    fontSize: 10.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? c.text : c.faint,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Where the lit pill sits: one of five equal slots, Irene's in the middle.
    const slots = {
      DockTab.today: 0,
      DockTab.pattern: 1,
      DockTab.practices: 3,
      DockTab.me: 4,
    };

    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            height: 66,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: dock,
                borderRadius: BorderRadius.circular(33),
                border: Border.all(color: c.line),
                boxShadow: [
                  BoxShadow(
                    color: night
                        ? const Color(0x73000000)
                        : const Color(0x1F1C1D45),
                    blurRadius: 30,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final slot = box.maxWidth / 5;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          key: const Key('dock-pill'),
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          left: slots[current]! * slot + (slot - 52) / 2,
                          top: 11,
                          width: 52,
                          height: 30,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.accent.withValues(
                                alpha: night ? 0.20 : 0.16,
                              ),
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                        ),
                        Row(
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
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
                button: true,
                label: 'Talk to Irene',
                excludeSemantics: true,
                child: _Press(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onIrene();
                  },
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: dock,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.line),
                      boxShadow: [
                        BoxShadow(
                          color: c.accent.withValues(alpha: night ? 0.28 : 0.22),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const IreneMoon(size: 62),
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
