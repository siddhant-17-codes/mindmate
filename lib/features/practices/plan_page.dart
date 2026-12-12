import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import 'practice_widgets.dart';
import 'practices_page.dart';

/// A "How do you want to feel?" plan: three practices in order, ticked off
/// as you finish them.
class PlanPage extends StatefulWidget {
  const PlanPage({super.key, required this.plan});

  final FeelPlan plan;

  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  final _done = <String>{};

  Future<void> _open(Practice p) async {
    final finished = await openPractice(context, p);
    if (finished == true && mounted) setState(() => _done.add(p.id));
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final items = plan.items;
    final next = items.where((p) => !_done.contains(p.id)).firstOrNull;
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          return Scaffold(
            appBar: AppBar(),
            body: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(goalIcon(plan.goal), color: c.accent),
                          const SizedBox(width: 8),
                          Text(
                            '${items.length} STEPS · '
                            '${(plan.seconds / 60).round()} MIN',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.3,
                              color: c.faint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(plan.title, style: text.headlineMedium),
                      const SizedBox(height: 8),
                      Text(
                        plan.intro,
                        style: TextStyle(color: c.muted, height: 1.5),
                      ),
                      const SizedBox(height: 20),
                      for (var i = 0; i < items.length; i++) ...[
                        _PlanStep(
                          n: i + 1,
                          practice: items[i],
                          done: _done.contains(items[i].id),
                          last: i == items.length - 1,
                          onTap: () => _open(items[i]),
                        ),
                      ],
                    ],
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: next == null
                        ? MmButton.secondary(
                            label: 'All done. Back to Practices',
                            onPressed: () => Navigator.of(context).pop(),
                          )
                        : MmButton.primary(
                            label: _done.isEmpty
                                ? 'Start with ${next.name}'
                                : 'Next: ${next.name}',
                            onPressed: () => _open(next),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PlanStep extends StatelessWidget {
  const _PlanStep({
    required this.n,
    required this.practice,
    required this.done,
    required this.last,
    required this.onTap,
  });

  final int n;
  final Practice practice;
  final bool done;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final p = practice;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The timeline: a numbered dot and a line down to the next.
          SizedBox(
            width: 30,
            child: Column(
              children: [
                const SizedBox(height: 26),
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? c.accent : c.surface2,
                  ),
                  child: done
                      ? Icon(Icons.check, size: 16, color: c.onButton)
                      : Text(
                          '$n',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
                if (!last)
                  Expanded(
                    child: Container(width: 2, color: c.line),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MmCard(
                padding: const EdgeInsets.all(12),
                onTap: onTap,
                child: Row(
                  children: [
                    PracticeArt(practice: p, size: 54),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              decoration:
                                  done ? TextDecoration.lineThrough : null,
                              decorationColor: c.muted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${p.kind.section.title} · ${p.durationLabel}',
                            style: TextStyle(fontSize: 13, color: c.muted),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      p.kind.guided
                          ? Icons.play_circle_outline
                          : Icons.chevron_right,
                      color: c.faint,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
