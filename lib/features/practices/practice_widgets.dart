import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/lunar_moon.dart';
import '../../ui/mm_themed.dart';
import '../checkin/checkin_store.dart';
import 'practice_data.dart';
import 'pose_figure.dart';

/// Today's mood, if the person has checked in today.
Future<int?> todaysMood(WidgetRef ref, {DateTime? now}) async {
  final key = checkinDay(now ?? DateTime.now());
  try {
    final checkins = await ref
        .read(recentCheckinsProvider.future)
        .timeout(const Duration(seconds: 3));
    for (final c in checkins) {
      if (c.day == key) return c.mood;
    }
  } catch (_) {
    // Not loaded or offline: save without it.
  }
  return null;
}

/// After a practice: one optional tap, "Compared to before, you feel:
/// Better, Same or Worse". Saves the session either way (the day's mood is
/// kept as the "before"). Returns the answer, or null if skipped.
Future<MoodChange?> finishPractice(
  BuildContext context,
  WidgetRef ref,
  Practice practice, {
  int? seconds,
}) async {
  final mood = todaysMood(ref);
  // Themed here, as it can be opened from above a screen's own theme.
  final change = await showModalBottomSheet<MoodChange>(
    context: context,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (context) => const MmThemed(child: _ChangeSheet()),
  );
  try {
    await ref
        .read(sessionStoreProvider)
        .add(
          practice.id,
          seconds: seconds,
          moodBefore: await mood,
          change: change?.value,
        );
  } catch (_) {
    // Saving is a bonus for "Helped you"; never block the person.
  }
  return change;
}

class _ChangeSheet extends StatelessWidget {
  const _ChangeSheet();

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).bottomSheetTheme.backgroundColor ?? c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 32,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: c.faint,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Well done.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Compared to before, how do you feel?',
              style: TextStyle(color: c.muted, height: 1.5),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (final m in MoodChange.values.reversed) ...[
                  if (m != MoodChange.better) const SizedBox(width: 8),
                  Expanded(child: _ChangeButton(change: m)),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'This shows which practices help you most.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.faint, fontSize: 12),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Skip', style: TextStyle(color: c.muted)),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _ChangeButton extends StatelessWidget {
  const _ChangeButton({required this.change});

  final MoodChange change;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final level = switch (change) {
      MoodChange.better => 5,
      MoodChange.same => 3,
      MoodChange.worse => 1,
    };
    final icon = switch (change) {
      MoodChange.better => Icons.arrow_upward_rounded,
      MoodChange.same => Icons.drag_handle_rounded,
      MoodChange.worse => Icons.arrow_downward_rounded,
    };
    return Material(
      color: c.surface2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).pop(change),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(
                icon,
                color: level == 5 ? c.accent : c.muted,
                semanticLabel: change.label,
              ),
              const SizedBox(height: 6),
              Text(
                change.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The icon for a goal.
IconData goalIcon(PracticeGoal g) => switch (g) {
  PracticeGoal.calm => Icons.waves,
  PracticeGoal.sleep => Icons.bedtime_outlined,
  PracticeGoal.energy => Icons.wb_sunny_outlined,
  PracticeGoal.focus => Icons.center_focus_strong_outlined,
};

/// The icon for a practice that has no figure or moon.
IconData practiceIcon(Practice p) => switch (p.id) {
  'sound_rain' => Icons.water_drop_outlined,
  'sound_ocean' => Icons.waves,
  'sound_night' => Icons.nightlight_outlined,
  'sound_drone' => Icons.graphic_eq,
  'sound_bowls' => Icons.radio_button_unchecked,
  'sound_brown' => Icons.blur_on,
  'journal' => Icons.edit_outlined,
  'walk' => Icons.directions_walk,
  'hydrate' => Icons.local_drink_outlined,
  'gratitude' => Icons.favorite_border,
  'music' => Icons.music_note_outlined,
  'unplug' => Icons.phonelink_off,
  'read' => Icons.menu_book_outlined,
  'nap' => Icons.hotel_outlined,
  'declutter' => Icons.inventory_2_outlined,
  'detox' => Icons.do_not_disturb_on_outlined,
  'stretch' => Icons.accessibility_new,
  _ => goalIcon(p.goal),
};

/// The picture for a practice: its figure for yoga, the first pose for a
/// flow, the moon for breathing and quiet, an icon for the rest. Sits on a
/// small piece of night sky.
class PracticeArt extends StatelessWidget {
  const PracticeArt({
    super.key,
    required this.practice,
    this.size = 56,
    this.radius = 16,
  });

  final Practice practice;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final p = practice;
    final pose = switch (p.kind) {
      PracticeKind.yoga => p.id,
      PracticeKind.flow => p.flow.first.pose,
      _ => null,
    };
    final Widget art = switch (p.kind) {
      PracticeKind.yoga || PracticeKind.flow => Padding(
        padding: EdgeInsets.all(size * 0.06),
        child: Center(child: PoseFigure(pose: pose!)),
      ),
      PracticeKind.breathing => Center(
        child: _Rings(size: size * 0.7, color: c.moonLit),
      ),
      PracticeKind.quiet => Center(child: LunarMoon(size: size * 0.9)),
      _ => Center(
        child: Icon(practiceIcon(p), color: c.moonLit, size: size * 0.42),
      ),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [c.skyTop, c.surface2],
          ),
        ),
        child: art,
      ),
    );
  }
}

/// Three soft rings: the sign for breathing.
class _Rings extends StatelessWidget {
  const _Rings({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (f, a) in [(1.0, 0.25), (0.72, 0.5), (0.44, 1.0)])
            Container(
              width: size * f,
              height: size * f,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(alpha: a),
                  width: 1.6,
                ),
                color: a == 1.0 ? color.withValues(alpha: 0.9) : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// A small rounded label, e.g. "Harder" or "Helped you 3 times".
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: strong ? c.accent.withValues(alpha: 0.16) : c.surface2,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: strong ? c.accent : c.muted,
        ),
      ),
    );
  }
}

/// Section heading on Practices: title, a short line, and an optional
/// "See all" link.
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.onSeeAll,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 26, 0, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(color: c.muted, fontSize: 13)),
              ],
            ),
          ),
          if (onSeeAll != null)
            TextButton(onPressed: onSeeAll, child: const Text('See all')),
        ],
      ),
    );
  }
}
