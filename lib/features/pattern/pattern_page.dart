import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/nav.dart';
import '../../app/theme/mm_colors.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_phase.dart';
import '../../ui/sky_header.dart';
import '../checkin/checkin_store.dart';
import '../shell/dock.dart';
import '../signal/signal_card.dart';
import 'pattern_data.dart';

/// Your pattern: Early Signal, the last four weeks, what goes with your mood
/// and your screenings. Everything comes from the person's own data, and
/// each part says when there is not enough of it yet.
class PatternPage extends ConsumerWidget {
  const PatternPage({super.key, this.now});

  /// Today, for tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MmThemed(
      child: Builder(builder: (context) => _build(context, ref)),
    );
  }

  Widget _build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final checkins = ref.watch(recentCheckinsProvider).valueOrNull ?? const [];
    final screenings = ref.watch(screeningsProvider).valueOrNull ?? const [];
    final signal = ref.watch(earlySignalProvider);
    final today = now ?? DateTime.now();
    final left = patternAfter - checkins.length;

    return Scaffold(
      body: ListView(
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
                    : 'Built only from your own check-ins.',
                style: TextStyle(color: c.muted, fontSize: 14),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._signal(context, signal),
              const SizedBox(height: 12),
              _Month(checkins: checkins, today: today),
              const SizedBox(height: 12),
              _WhatGoesWith(checkins: checkins),
              const SizedBox(height: 12),
              _Screenings(records: screenings),
              const SizedBox(height: 12),
              _Numbers(checkins: checkins, today: today),
            ],
          ),
        ),
      ],
      ),
    );
  }

  List<Widget> _signal(BuildContext context, SignalState s) {
    final c = MmColors.of(context);
    if (s.visible.isNotEmpty) {
      return [
        for (final shown in s.visible) ...[
          SignalCard(shown: shown, showWhy: true, usual: s.report.median),
          const SizedBox(height: 12),
        ],
      ]..removeLast();
    }
    final r = s.report;
    if (!r.ready) {
      const need = 10;
      final have = r.baselineCheckins;
      return [
        _Section(
          title: 'Early Signal',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Early Signal gently tells you when your mood stays below '
                'your own usual. It needs $need check-ins from the weeks '
                'before this one to learn your usual.',
                style: TextStyle(color: c.muted, height: 1.5),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (have / need).clamp(0, 1).toDouble(),
                  minHeight: 6,
                  color: c.accent,
                  backgroundColor: c.surface2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$have of $need',
                style: TextStyle(fontSize: 12, color: c.faint),
              ),
            ],
          ),
        ),
      ];
    }
    final usual = r.median == null
        ? null
        : moodNames[(r.median!.round() - 1).clamp(0, 4)];
    return [
      _Section(
        title: 'Early Signal',
        child: Text(
          'Nothing to flag. Your recent days are close to your usual'
          '${usual == null ? '' : ' ($usual)'}.',
          style: TextStyle(color: c.muted, height: 1.5),
        ),
      ),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return MmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.headlineSmall?.copyWith(fontSize: 20),
                ),
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// The last 28 days as moons, in weeks, oldest first.
class _Month extends StatelessWidget {
  const _Month({required this.checkins, required this.today});

  final List<Checkin> checkins;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final weeks = [
      for (var w = 3; w >= 0; w--)
        weekMoods(checkins, today.subtract(Duration(days: 7 * w))),
    ];
    final letters = [
      for (var i = 6; i >= 0; i--)
        DateFormat('E').format(today.subtract(Duration(days: i)))[0],
    ];
    return _Section(
      title: 'Last 4 weeks',
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final l in letters)
                SizedBox(
                  width: 30,
                  child: Text(
                    l,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.faint,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final week in weeks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [for (final m in week) MoonPhase(level: m, size: 30)],
              ),
            ),
        ],
      ),
    );
  }
}

/// Sleep and tags that go with a different mood, once there is enough data.
class _WhatGoesWith extends StatelessWidget {
  const _WhatGoesWith({required this.checkins});

  final List<Checkin> checkins;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final points = [for (final x in checkins) x.point];
    final sleep = const Insights().sleep(points);
    final tags = const Insights()
        .tagEffects(points)
        .where((e) => e.difference.abs() >= 0.5)
        .take(3)
        .toList();
    final nights = checkins.where((x) => x.sleepHours != null).length;
    final lines = <String>[
      if (sleep?.shortSleepDifference case final d? when d.abs() >= 0.5)
        'After less than 6 hours of sleep, your mood is usually ${phases(d)} '
            '${d < 0 ? 'lower' : 'higher'}.'
      else if (sleep != null)
        'Over ${sleep.days} nights, short sleep has not made a clear '
            'difference to your mood.',
      for (final e in tags)
        'On days you tag ${e.tag}, your mood is usually '
            '${phases(e.difference)} ${e.difference < 0 ? 'lower' : 'higher'}.',
    ];
    return _Section(
      title: 'What goes with your mood',
      child: lines.isEmpty
          ? Text(
              'After 14 nights with sleep, and a few days with each tag, '
              "you'll see what tends to go with better and harder days. "
              'Sleep logged so far: $nights of 14.',
              style: TextStyle(color: c.muted, height: 1.5),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final l in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(l, style: const TextStyle(height: 1.5)),
                  ),
              ],
            ),
    );
  }
}

/// The latest PHQ-9 and GAD-7 scores and how they changed.
class _Screenings extends StatelessWidget {
  const _Screenings({required this.records});

  final List<ScreeningRecord> records;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    Widget line(Instrument i, String name) {
      final scores = [
        for (final r in records)
          if (r.instrument == i) r,
      ];
      if (scores.isEmpty) {
        return Text(
          '$name (${i.title}): not taken yet',
          style: TextStyle(color: c.muted),
        );
      }
      final last = scores.last;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$name (${i.title})',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            '${scoreTrend([for (final s in scores) s.score])} · latest '
            '${i.severityFor(last.score).label}, '
            '${DateFormat('d MMM').format(last.takenAt)}',
            style: TextStyle(color: c.muted),
          ),
        ],
      );
    }

    return _Section(
      title: 'Screenings',
      action: TextButton(
        onPressed: () => Nav.push('/screening'),
        child: Text(
          'Take one',
          style: TextStyle(color: c.accent, fontWeight: FontWeight.w700),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          line(Instrument.phq9, 'Low-mood check'),
          const SizedBox(height: 10),
          line(Instrument.gad7, 'Worry check'),
        ],
      ),
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.checkins, required this.today});

  final List<Checkin> checkins;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cutoff = checkinDay(today.subtract(const Duration(days: 29)));
    final month = checkins.where((x) => x.day.compareTo(cutoff) >= 0).toList();
    final sleeps = [
      for (final x in month)
        if (x.sleepHours != null) x.sleepHours!,
    ];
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
    final typical = month.isEmpty
        ? '–'
        : moodNames[(month.fold<int>(0, (s, x) => s + x.mood) / month.length)
                  .round() -
              1];
    final sleep = sleeps.isEmpty
        ? '–'
        : '${(sleeps.reduce((a, b) => a + b) / sleeps.length).toStringAsFixed(1)} h';
    return MmCard(
      child: Row(
        children: [
          stat('check-ins, 30 days', '${month.length}'),
          stat('typical mood', typical),
          stat('average sleep', sleep),
        ],
      ),
    );
  }
}
