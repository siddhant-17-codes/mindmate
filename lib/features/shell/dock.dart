import 'package:flutter/material.dart';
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
  });

  final DockTab current;
  final ValueChanged<DockTab> onTab;
  final VoidCallback onIrene;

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
          onTap: () => onTab(t),
          radius: 32,
          child: SizedBox(
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(active ? on : off, size: 24, color: active ? c.text : c.faint),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? c.text : c.faint,
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: active ? c.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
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
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
                button: true,
                label: 'Talk to Irene',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onIrene,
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
