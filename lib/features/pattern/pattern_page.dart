import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_card.dart';
import '../../ui/moon_phase.dart';
import '../../ui/sky_header.dart';
import '../checkin/checkin_store.dart';
import '../shell/dock.dart';

/// Your pattern: the last two weeks of moons and a few plain numbers.
/// (The fuller pattern view and Early Signal build on this.)
class PatternPage extends ConsumerWidget {
  const PatternPage({super.key, this.now});

  /// Today, for tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final checkins = ref.watch(recentCheckinsProvider).valueOrNull ?? const [];
    final today = now ?? DateTime.now();
    final last14 = [
      ...weekMoods(checkins, today.subtract(const Duration(days: 7))),
      ...weekMoods(checkins, today),
    ];
    final cutoff = checkinDay(today.subtract(const Duration(days: 29)));
    final month = checkins.where((x) => x.day.compareTo(cutoff) >= 0).toList();
    final sleeps = [
      for (final x in month)
        if (x.sleepHours != null) x.sleepHours!,
    ];
    final left = patternAfter - checkins.length;

    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: text.headlineSmall),
          const SizedBox(height: 2),
          Text(label, style: text.bodySmall),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: Dock.height + 24),
      children: [
        SkyHeader(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 28),
              Text('Your pattern', style: text.headlineMedium),
              const SizedBox(height: 6),
              Text(
                left > 0
                    ? '$left more check-in${left == 1 ? '' : 's'} until your '
                        'first pattern.'
                    : 'Built from your own check-ins.',
                style: TextStyle(color: c.muted, fontSize: 14),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            children: [
              MmCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Last 14 days', style: text.titleMedium),
                    const SizedBox(height: 14),
                    for (final row in [last14.sublist(0, 7), last14.sublist(7)])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final m in row) MoonPhase(level: m, size: 30),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              MmCard(
                child: Row(
                  children: [
                    stat('check-ins, 30 days', '${month.length}'),
                    stat(
                      'typical mood',
                      month.isEmpty
                          ? '–'
                          : moodNames[(month.fold<int>(0, (s, x) => s + x.mood) /
                                      month.length)
                                  .round() -
                              1],
                    ),
                    stat(
                      'average sleep',
                      sleeps.isEmpty
                          ? '–'
                          : '${(sleeps.reduce((a, b) => a + b) / sleeps.length).toStringAsFixed(1)} h',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
