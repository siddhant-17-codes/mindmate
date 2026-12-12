import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_card.dart';
import 'practice_data.dart';

/// Today's step: one small thing for the day, with Mark done and Another.
class StepCard extends ConsumerStatefulWidget {
  const StepCard({super.key, required this.day, this.mood});

  /// `YYYY-MM-DD`.
  final String day;

  /// Today's mood, if checked in: a heavy day gets a gentler step.
  final int? mood;

  @override
  ConsumerState<StepCard> createState() => _StepCardState();
}

class _StepCardState extends ConsumerState<StepCard> {
  int _swaps = 0;

  Future<void> _save(String title, bool done, {required bool isNew}) async {
    try {
      await ref
          .read(stepStoreProvider)
          .save(
            widget.day,
            SavedStep(title: title, done: done),
            isNew: isNew,
          );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final saved = ref.watch(todayStepProvider(widget.day)).valueOrNull;
    final title =
        saved?.title ?? stepFor(widget.day, mood: widget.mood, swaps: _swaps);
    final done = saved?.done ?? false;

    return MmCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "TODAY'S STEP",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                    color: c.faint,
                  ),
                ),
              ),
              if (!done)
                SizedBox(
                  width: 32,
                  height: 32,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: 'Another step',
                    iconSize: 18,
                    onPressed: () {
                      final next = stepFor(
                        widget.day,
                        mood: widget.mood,
                        swaps: _swaps + 1,
                      );
                      setState(() => _swaps++);
                      if (saved != null) _save(next, false, isNew: false);
                    },
                    icon: Icon(Icons.refresh, color: c.muted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.35,
              decoration: done ? TextDecoration.lineThrough : null,
              decorationColor: c.muted,
              color: done ? c.muted : c.text,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: Material(
              color: done ? c.accent.withValues(alpha: 0.16) : c.surface2,
              shape: StadiumBorder(
                side: BorderSide(color: done ? c.accent : c.line),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => _save(title, !done, isNew: saved == null),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            done ? Icons.check_circle : Icons.check,
                            size: 16,
                            color: done ? c.accent : c.text,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            done ? 'Done · undo' : 'Mark done',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: done ? c.accent : c.text,
                            ),
                          ),
                        ],
                      ),
                    ),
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
