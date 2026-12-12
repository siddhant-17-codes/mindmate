import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_themed.dart';
import 'practice_widgets.dart';

/// A small act (a walk, a glass of water, a gratitude note): what to do,
/// step by step, why it helps, and "I did this".
class SmallActPage extends ConsumerWidget {
  const SmallActPage({super.key, required this.practice});

  final Practice practice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = practice;
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          Widget heading(String s) => Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 10),
            child: Text(
              s,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          );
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
                      Align(
                        alignment: Alignment.centerLeft,
                        child: PracticeArt(practice: p, size: 72, radius: 22),
                      ),
                      const SizedBox(height: 16),
                      Text(p.name, style: text.headlineMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          Tag(p.durationLabel),
                          for (final g in p.goals) Tag(g.label),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        p.description,
                        style: const TextStyle(fontSize: 15, height: 1.5),
                      ),
                      if (p.steps.isNotEmpty) ...[
                        heading('How to do it'),
                        for (var i = 0; i < p.steps.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: c.surface2,
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      p.steps[i],
                                      style: const TextStyle(height: 1.45),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      if (p.benefits.isNotEmpty) ...[
                        heading('Why it helps'),
                        for (final b in p.benefits)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 18,
                                  color: c.accent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(child: Text(b)),
                              ],
                            ),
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
                    child: MmButton.primary(
                      label: 'I did this',
                      onPressed: () async {
                        await finishPractice(context, ref, p);
                        if (context.mounted) Navigator.of(context).pop(true);
                      },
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
