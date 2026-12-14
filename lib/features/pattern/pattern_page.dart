import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../app/theme/mm_theme.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_phase.dart';
import '../../ui/sky_header.dart';
import '../../screens/screening/screening_choice_page.dart'
    show screeningName, showScreeningInfo;
import '../../screens/screening/screening_page.dart';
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
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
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
        // The first card rises into the sky, as on Today.
        Transform.translate(
          offset: const Offset(0, -26),
          child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Glance(checkins: checkins, today: today),
              const SizedBox(height: 12),
              ..._signal(context, signal),
              const SizedBox(height: 12),
              _Month(checkins: checkins, today: today),
              const SizedBox(height: 12),
              _MoodChart(checkins: checkins, today: today),
              const SizedBox(height: 12),
              _WhatGoesWith(checkins: checkins),
              const SizedBox(height: 12),
              _Screenings(records: screenings, today: today),
            ],
          ),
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

/// The days of the four weeks ending [today], oldest first, in rows of 7.
List<List<DateTime>> _fourWeeks(DateTime today) {
  final end = DateTime(today.year, today.month, today.day);
  return [
    for (var w = 3; w >= 0; w--)
      [
        for (var i = 6; i >= 0; i--)
          end.subtract(Duration(days: 7 * w + i)),
      ],
  ];
}

/// "16–22 Nov", or "28 Nov–4 Dec" across months.
String weekRange(DateTime from, DateTime to) => from.month == to.month
    ? '${from.day}–${DateFormat('d MMM').format(to)}'
    : '${DateFormat('d MMM').format(from)}–${DateFormat('d MMM').format(to)}';

/// The last 28 days as moons, a week per row with its dates. Tap a day to
/// see what was saved.
class _Month extends StatelessWidget {
  const _Month({required this.checkins, required this.today});

  final List<Checkin> checkins;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final byDay = {for (final x in checkins) x.day: x};
    final weeks = _fourWeeks(today);
    final todayKey = checkinDay(today);
    const labelWidth = 76.0;
    Widget cell(Widget child) => Expanded(child: Center(child: child));
    return _Section(
      title: 'Mood calendar',
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: labelWidth),
              for (final d in weeks.last)
                cell(
                  Text(
                    DateFormat('E').format(d)[0],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.faint,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (final week in weeks)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: labelWidth,
                    child: Text(
                      weekRange(week.first, week.last),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: TextStyle(fontSize: 10.5, color: c.muted),
                    ),
                  ),
                  for (final d in week)
                    cell(
                      _Day(
                        date: d,
                        checkin: byDay[checkinDay(d)],
                        today: checkinDay(d) == todayKey,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Text(
            'Tap a moon to see that day.',
            style: TextStyle(fontSize: 12, color: c.faint),
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.date, required this.checkin, required this.today});

  final DateTime date;
  final Checkin? checkin;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final saved = checkin;
    final label = DateFormat('EEEE d MMMM').format(date);
    return Semantics(
      button: saved != null,
      label: saved == null
          ? '$label, no check-in'
          : '$label, ${moodNames[saved.mood - 1]}',
      excludeSemantics: true,
      child: InkResponse(
        radius: 22,
        onTap: saved == null ? null : () => showDaySheet(context, date, saved),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: today
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.accent, width: 1.5),
                )
              : null,
          child: MoonPhase(level: saved?.mood ?? 0, size: 26),
        ),
      ),
    );
  }
}

/// What was saved on one day.
Future<void> showDaySheet(BuildContext context, DateTime date, Checkin x) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final c = MmColors.of(context);
      final text = Theme.of(context).textTheme;
      final sleep = sleepChoiceFor(x.sleepHours);
      Widget fact(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              child: Text(label, style: TextStyle(color: c.muted)),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('EEEE, d MMMM').format(date),
                style: TextStyle(fontSize: 13, color: c.muted),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  MoonPhase(level: x.mood, size: 52),
                  const SizedBox(width: 14),
                  Text(moodNames[x.mood - 1], style: text.headlineMedium),
                ],
              ),
              const SizedBox(height: 18),
              fact(
                'Energy',
                x.energy == null ? 'Not added' : energyNames[x.energy! - 1],
              ),
              fact(
                'Sleep',
                sleep == null ? 'Not added' : sleepChoices[sleep].label,
              ),
              fact(
                'Tags',
                x.tags.isEmpty ? 'None' : x.tags.map(tagLabel).join(', '),
              ),
              if ((x.note ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('Note', style: TextStyle(color: c.muted)),
                const SizedBox(height: 4),
                Text(x.note!.trim(), style: const TextStyle(height: 1.5)),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Mood day by day over the four weeks, as a line with a dot per check-in.
/// Missed days leave a gap.
class _MoodChart extends StatelessWidget {
  const _MoodChart({required this.checkins, required this.today});

  final List<Checkin> checkins;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final byDay = {for (final x in checkins) x.day: x.mood};
    final weeks = _fourWeeks(today);
    final days = [for (final w in weeks) ...w];
    final moods = [for (final d in days) byDay[checkinDay(d)]];
    final averages = [
      for (final w in weeks)
        () {
          final m = [
            for (final d in w)
              if (byDay[checkinDay(d)] case final v?) v,
          ];
          return m.isEmpty
              ? '–'
              : moodNames[(m.reduce((a, b) => a + b) / m.length).round() - 1];
        }(),
    ];
    return _Section(
      title: 'Mood over 4 weeks',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 150,
            child: CustomPaint(
              size: Size.infinite,
              painter: _ChartPainter(
                moods: moods,
                colors: c,
                labelStyle: TextStyle(
                  fontFamily: MmTheme.sans,
                  fontSize: 10,
                  color: c.faint,
                ),
                dates: [
                  for (final w in weeks) DateFormat('d MMM').format(w.first),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Week by week: ${averages.join(' → ')}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Each dot is a day. Gaps are days without a check-in.',
            style: TextStyle(fontSize: 12, color: c.faint),
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.moods,
    required this.colors,
    required this.labelStyle,
    required this.dates,
  });

  final List<int?> moods;
  final MmColors colors;
  final TextStyle labelStyle;
  final List<String> dates;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 46.0;
    const bottom = 20.0;
    const top = 6.0;
    final w = size.width - left - 4;
    final h = size.height - bottom - top;
    double y(int mood) => top + h - (mood - 1) / 4 * h;
    double x(int i) => left + (moods.length == 1 ? 0 : i / (moods.length - 1) * w);

    void label(String s, Offset at, {bool right = false}) {
      final tp = TextPainter(
        text: TextSpan(text: s, style: labelStyle),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(canvas, right ? at - Offset(tp.width, tp.height / 2) : at);
    }

    final grid = Paint()
      ..color = colors.line
      ..strokeWidth = 1;
    for (var m = 1; m <= 5; m++) {
      canvas.drawLine(Offset(left, y(m)), Offset(left + w, y(m)), grid);
      label(moodNames[m - 1], Offset(left - 8, y(m)), right: true);
    }
    for (var i = 0; i < dates.length; i++) {
      label(dates[i], Offset(x(i * 7), size.height - bottom + 6));
    }

    final line = Paint()
      ..color = colors.accent
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < moods.length; i++) {
      final a = moods[i - 1], b = moods[i];
      if (a != null && b != null) {
        canvas.drawLine(Offset(x(i - 1), y(a)), Offset(x(i), y(b)), line);
      }
    }
    final dot = Paint()..color = colors.accent;
    final hole = Paint()..color = colors.surface;
    for (var i = 0; i < moods.length; i++) {
      final m = moods[i];
      if (m == null) continue;
      canvas.drawCircle(Offset(x(i), y(m)), 3.5, dot);
      if (i < moods.length - 1) {
        canvas.drawCircle(Offset(x(i), y(m)), 1.5, hole);
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.moods != moods || old.colors != colors;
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

/// The two questionnaires (low mood and worry): when you last took each,
/// where it landed, how it moved, and a way to take it again.
class _Screenings extends StatelessWidget {
  const _Screenings({required this.records, required this.today});

  final List<ScreeningRecord> records;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return _Section(
      title: 'Mood and worry checks',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Two short questionnaires about the last two weeks. Take one '
            'every couple of weeks to see how things change. They are not '
            'a diagnosis.',
            style: TextStyle(fontSize: 13, height: 1.45, color: c.muted),
          ),
          const SizedBox(height: 14),
          _ScreeningTile(
            instrument: Instrument.phq9,
            icon: Icons.cloud_outlined,
            records: records,
            today: today,
          ),
          const SizedBox(height: 10),
          _ScreeningTile(
            instrument: Instrument.gad7,
            icon: Icons.air,
            records: records,
            today: today,
          ),
        ],
      ),
    );
  }
}

/// How the latest score compares with the one before, in plain words.
String screeningChange(List<int> scores) {
  if (scores.length < 2) return 'Your first check';
  final d = scores.last - scores[scores.length - 2];
  if (d == 0) return 'Same as last time';
  return '${d.abs()} ${d < 0 ? 'lower' : 'higher'} than last time';
}

String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _ScreeningTile extends StatelessWidget {
  const _ScreeningTile({
    required this.instrument,
    required this.icon,
    required this.records,
    required this.today,
  });

  final Instrument instrument;
  final IconData icon;
  final List<ScreeningRecord> records;
  final DateTime today;

  static const _gapDays = 14;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final mine = [
      for (final r in records)
        if (r.instrument == instrument) r,
    ];
    final scores = [for (final r in mine) r.score];
    final last = mine.isEmpty ? null : mine.last;
    final since =
        last == null
            ? null
            : DateTime(today.year, today.month, today.day)
                .difference(
                  DateTime(
                    last.takenAt.year,
                    last.takenAt.month,
                    last.takenAt.day,
                  ),
                )
                .inDays;
    final soon = since != null && since < _gapDays;
    final String detail;
    if (last == null) {
      detail =
          '${instrument.items.length} questions · about 2 minutes';
    } else if (soon) {
      detail =
          '${screeningChange(scores)} · best to wait until '
          '${DateFormat('d MMM').format(last.takenAt.add(const Duration(days: _gapDays)))}';
    } else {
      detail = screeningChange(scores);
    }
    return Material(
      color: c.surface2,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: Key('screening-${instrument.name}'),
        borderRadius: BorderRadius.circular(18),
        onTap:
            () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ScreeningPage(instrument: instrument),
              ),
            ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 20, color: c.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      screeningName(instrument),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (last != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: c.accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _capital(instrument.severityFor(last.score).label),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: c.accent,
                              ),
                            ),
                          ),
                        Text(
                          last == null
                              ? 'Not taken yet'
                              : 'Last taken ${DateFormat('d MMM').format(last.takenAt)}',
                          style: TextStyle(fontSize: 12.5, color: c.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: TextStyle(fontSize: 12.5, color: c.faint),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (scores.length >= 2)
                          _Bars(scores: scores, max: instrument.maxScore),
                        const Spacer(),
                        Text(
                          last == null
                              ? 'Take'
                              : (soon ? 'Again' : 'Take again'),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: c.accent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'What is ${instrument.title}?',
                visualDensity: VisualDensity.compact,
                onPressed: () => showScreeningInfo(context, instrument),
                icon: Icon(Icons.info_outline, size: 20, color: c.faint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The last few scores as small bars, the newest lit.
class _Bars extends StatelessWidget {
  const _Bars({required this.scores, required this.max});

  final List<int> scores;
  final int max;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final shown =
        scores.length > 6 ? scores.sublist(scores.length - 6) : scores;
    return SizedBox(
      height: 26,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < shown.length; i++) ...[
            Container(
              key: Key('bar-$i'),
              width: 10,
              height: 4 + 22 * (shown[i] / max).clamp(0.0, 1.0),
              decoration: BoxDecoration(
                color:
                    i == shown.length - 1
                        ? c.accent
                        : c.accent.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 5),
          ],
        ],
      ),
    );
  }
}

/// This month at a glance: four plain numbers in a grid.
class _Glance extends StatelessWidget {
  const _Glance({required this.checkins, required this.today});

  final List<Checkin> checkins;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final cutoff = checkinDay(today.subtract(const Duration(days: 29)));
    final month = checkins.where((x) => x.day.compareTo(cutoff) >= 0).toList();
    final sleeps = [
      for (final x in month)
        if (x.sleepHours != null) x.sleepHours!,
    ];
    final typical = month.isEmpty
        ? null
        : (month.fold<int>(0, (s, x) => s + x.mood) / month.length).round();
    final tagCounts = <String, int>{};
    for (final x in month) {
      for (final t in x.tags) {
        tagCounts[t] = (tagCounts[t] ?? 0) + 1;
      }
    }
    final topTag = tagCounts.isEmpty
        ? null
        : (tagCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .first
              .key;

    Widget tile(String label, Widget value) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.surface2,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 32, child: Align(alignment: Alignment.centerLeft, child: value)),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
          ],
        ),
      ),
    );
    Widget big(String s) => Text(
      s,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 22),
    );

    return _Section(
      title: 'Last 30 days',
      child: Column(
        children: [
          Row(
            children: [
              tile('check-ins', big('${month.length} of 30')),
              const SizedBox(width: 10),
              tile(
                'typical mood',
                typical == null
                    ? big('–')
                    : Row(
                        children: [
                          MoonPhase(level: typical, size: 24),
                          const SizedBox(width: 8),
                          Flexible(child: big(moodNames[typical - 1])),
                        ],
                      ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              tile(
                'average sleep',
                big(
                  sleeps.isEmpty
                      ? '–'
                      : '${(sleeps.reduce((a, b) => a + b) / sleeps.length).toStringAsFixed(1)} h',
                ),
              ),
              const SizedBox(width: 10),
              tile('most tagged', big(topTag == null ? '–' : tagLabel(topTag))),
            ],
          ),
        ],
      ),
    );
  }
}
