/// The context pack: what Irene may see of the person's recent pattern, in a
/// few plain sentences. Built on the phone and sent only when the person has
/// switched it on. Notes written in check-ins are never included.
library;

import 'checkin.dart';

/// A few plain sentences about the last 7 days of check-ins, or null when
/// there is nothing recent enough to say.
String? ireneContextSummary(List<Checkin> checkins, DateTime today) {
  final base = DateTime(today.year, today.month, today.day);
  String day(int back) => checkinDay(base.subtract(Duration(days: back)));
  final thisWeek = {for (var i = 0; i < 7; i++) day(i)};
  final lastWeek = {for (var i = 7; i < 14; i++) day(i)};
  final now = checkins.where((c) => thisWeek.contains(c.day)).toList();
  final before = checkins.where((c) => lastWeek.contains(c.day)).toList();
  if (now.isEmpty) return null;

  double avg(Iterable<num> xs) =>
      xs.fold<double>(0, (a, b) => a + b) / xs.length;
  final mood = avg(now.map((c) => c.mood));
  final parts = <String>[
    '${now.length} check-in${now.length == 1 ? '' : 's'} in the last 7 days.',
  ];

  final feel =
      mood <= 2.5
          ? 'mostly low'
          : mood < 3.5
          ? 'mixed'
          : 'mostly good';
  var moodLine = 'Mood $feel';
  if (before.length >= 2 && now.length >= 2) {
    final diff = mood - avg(before.map((c) => c.mood));
    moodLine +=
        diff <= -0.5
            ? ', lower than the week before'
            : diff >= 0.5
            ? ', better than the week before'
            : ', about the same as the week before';
  }
  parts.add('$moodLine.');

  final sleep = [
    for (final c in now)
      if (c.sleepHours != null) c.sleepHours!,
  ];
  if (sleep.length >= 2) {
    final hours = (avg(sleep) * 2).round() / 2;
    final shown =
        hours == hours.roundToDouble()
            ? hours.toStringAsFixed(0)
            : hours.toStringAsFixed(1);
    parts.add('Sleep about $shown hours a night.');
  }

  final counts = <String, int>{};
  for (final c in [...now, ...before]) {
    if (c.mood > 2) continue;
    for (final t in c.tags) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
  }
  final top =
      counts.entries.where((e) => e.value >= 2).toList()
        ..sort((a, b) => b.value.compareTo(a.value));
  if (top.isNotEmpty) {
    final names = top.take(2).map((e) => e.key).join(' and ');
    parts.add('Low days were often tagged $names.');
  }
  return parts.join(' ');
}
