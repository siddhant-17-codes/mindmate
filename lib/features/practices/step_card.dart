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
              if (!done) ...[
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
          if (!done)
            Semantics(
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  final picked = await showStepChooser(context, title);
                  if (picked == null || picked == title) return;
                  _save(picked, false, isNew: saved == null);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'Pick or write one',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: c.accent,
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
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

/// "Choose today's step": write your own, or pick one from the list.
/// Returns the chosen step, or null if closed.
Future<String?> showStepChooser(BuildContext context, String current) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _StepChooser(current: current),
  );
}

class _StepChooser extends StatefulWidget {
  const _StepChooser({required this.current});

  final String current;

  @override
  State<_StepChooser> createState() => _StepChooserState();
}

class _StepChooserState extends State<_StepChooser> {
  final _own = TextEditingController();

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  void _saveOwn() {
    final t = _own.text.trim();
    if (t.isNotEmpty) Navigator.of(context).pop(t);
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        children: [
          Text("Choose today's step", style: text.headlineSmall),
          const SizedBox(height: 6),
          Text(
            'Small is the point. Pick one you can really do today.',
            style: TextStyle(color: c.muted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _own,
            maxLength: stepMax,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saveOwn(),
            decoration: InputDecoration(
              labelText: 'Write my own',
              hintText: 'e.g. Call Nani after dinner',
              prefixIcon: const Icon(Icons.edit_outlined),
              suffixIcon: IconButton(
                tooltip: 'Use my step',
                onPressed: _saveOwn,
                icon: Icon(Icons.check_circle, color: c.accent),
              ),
            ),
          ),
          for (final e in stepLibrary.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 6),
              child: Text(
                e.key.label.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.3,
                  color: c.faint,
                ),
              ),
            ),
            for (final step in e.value)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(step, style: const TextStyle(fontSize: 14.5)),
                trailing: step == widget.current
                    ? Icon(Icons.check, color: c.accent, size: 18)
                    : null,
                onTap: () => Navigator.of(context).pop(step),
              ),
          ],
        ],
      ),
    );
  }
}
