import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_themed.dart';
import 'practice_widgets.dart';

/// A pose or self-care practice: what to do, step by step, and why.
class PracticeDetailPage extends ConsumerStatefulWidget {
  const PracticeDetailPage({super.key, required this.practice});

  final Practice practice;

  @override
  ConsumerState<PracticeDetailPage> createState() => _PracticeDetailState();
}

class _PracticeDetailState extends ConsumerState<PracticeDetailPage> {
  int? _before;

  Future<void> _done() async {
    await finishPractice(context, ref, widget.practice, moodBefore: _before);
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.practice;
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          Widget heading(String s) => Padding(
            padding: const EdgeInsets.only(top: 22, bottom: 10),
            child: Text(
              s,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          );
          return Scaffold(
            body: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: p.image == null ? null : 220,
                  backgroundColor: c.ground,
                  foregroundColor: c.text,
                  flexibleSpace: p.image == null
                      ? null
                      : FlexibleSpaceBar(
                          background: Image.asset(
                            p.image!,
                            fit: BoxFit.cover,
                            cacheWidth: 1080,
                          ),
                        ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  // Short enough to build at once.
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                      Text(p.name, style: text.headlineMedium),
                      const SizedBox(height: 6),
                      Text(
                        [
                          if (p.otherName != null) p.otherName!,
                          p.goal.label,
                          '${p.minutes} min',
                        ].join(' · '),
                        style: TextStyle(color: c.muted),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        p.description,
                        style: const TextStyle(fontSize: 15, height: 1.5),
                      ),
                      heading('Before you start, how do you feel?'),
                      MoodPick(
                        value: _before,
                        onChanged: (m) => setState(() => _before = m),
                      ),
                      if (p.steps.isNotEmpty) ...[
                        heading('Steps'),
                        for (var i = 0; i < p.steps.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: c.accent.withValues(alpha: 0.16),
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: c.accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 3),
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
                                Icon(Icons.check, size: 18, color: c.accent),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    b,
                                    style: const TextStyle(height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      if (p.kind == PracticeKind.yoga) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: c.surface2,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline, size: 18, color: c.muted),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  yogaCaution,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.5,
                                    color: c.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      MmButton.primary(label: 'I did this', onPressed: _done),
                    ],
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
