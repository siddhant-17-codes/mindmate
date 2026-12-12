import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/moon_phase.dart';
import 'practice_data.dart';

/// Five moons to pick a mood from. [value] is 1–5 or null.
class MoodPick extends StatelessWidget {
  const MoodPick({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Row(
      children: [
        for (var i = 1; i <= 5; i++) ...[
          if (i > 1) const SizedBox(width: 7),
          Expanded(
            child: Semantics(
              button: true,
              selected: value == i,
              label: moodNames[i - 1],
              excludeSemantics: true,
              child: Material(
                color: value == i
                    ? c.accent.withValues(alpha: 0.16)
                    : c.surface2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: value == i
                      ? BorderSide(color: c.accent, width: 1.5)
                      : BorderSide.none,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onChanged(i),
                  child: SizedBox(
                    height: 52,
                    child: Center(child: MoonPhase(level: i, size: 24)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Asks how the person feels after a practice and saves the session.
/// Returns when the sheet closes.
Future<void> finishPractice(
  BuildContext context,
  WidgetRef ref,
  Practice practice, {
  int? moodBefore,
  int? seconds,
}) async {
  final after = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (context) => _AfterSheet(practice: practice),
  );
  try {
    await ref
        .read(sessionStoreProvider)
        .add(
          practice.id,
          seconds: seconds,
          moodBefore: moodBefore,
          moodAfter: after,
        );
  } catch (_) {
    // Saving is a bonus for "what helps you"; never block the person.
  }
}

class _AfterSheet extends StatefulWidget {
  const _AfterSheet({required this.practice});

  final Practice practice;

  @override
  State<_AfterSheet> createState() => _AfterSheetState();
}

class _AfterSheetState extends State<_AfterSheet> {
  int? _mood;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Well done.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'How do you feel now? Over time this shows which practices '
              'help you most.',
              style: TextStyle(color: c.muted, height: 1.5),
            ),
            const SizedBox(height: 16),
            MoodPick(value: _mood, onChanged: (m) => setState(() => _mood = m)),
            const SizedBox(height: 18),
            MmButton.primary(
              label: 'Save',
              onPressed: _mood == null
                  ? null
                  : () => Navigator.of(context).pop(_mood),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Skip', style: TextStyle(color: c.muted)),
            ),
          ],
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
