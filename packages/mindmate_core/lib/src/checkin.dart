/// The daily check-in: what is saved, the words shown for each choice, and
/// the one-line "mirror" given back right after saving.
///
/// The mirror only says what the person's own check-ins show. Until there
/// are enough of them it says how many more are needed, never a guess.
library;

import 'insights.dart';
import 'journal.dart';

/// Mood names, 1 (heaviest) to 5 (brightest). The app draws them as moons.
const moodNames = ['Heavy', 'Low', 'Okay', 'Good', 'Bright'];

/// Energy names, 1 to 5.
const energyNames = ['Empty', 'Low', 'Steady', 'Good', 'Full'];

/// The tags a person can add. Saved in lower case.
const checkinTags = ['exams', 'work', 'family', 'friends', 'health', 'money'];

/// "exams" -> "Exams".
String tagLabel(String tag) =>
    tag.isEmpty ? tag : tag[0].toUpperCase() + tag.substring(1);

/// A sleep choice and the hours saved for it (the middle of the range).
class SleepChoice {
  const SleepChoice(this.label, this.hours);
  final String label;
  final double hours;
}

const sleepChoices = [
  SleepChoice('<5h', 4.5),
  SleepChoice('5–6h', 5.5),
  SleepChoice('6–7h', 6.5),
  SleepChoice('7–8h', 7.5),
  SleepChoice('8h+', 8.5),
];

/// The index in [sleepChoices] for saved [hours], or null.
int? sleepChoiceFor(double? hours) {
  if (hours == null) return null;
  for (var i = 0; i < sleepChoices.length; i++) {
    if (hours < sleepChoices[i].hours + 0.5) return i;
  }
  return sleepChoices.length - 1;
}

/// Under this many hours counts as a short night.
const shortSleepHours = 6.0;

/// The longest note a check-in may hold. The database rule allows the same.
const checkinNoteMax = 2000;

/// One day's check-in. [day] is `YYYY-MM-DD` in the person's time zone and is
/// also the document id, so there is at most one per day.
class Checkin {
  const Checkin({
    required this.day,
    required this.mood,
    this.energy,
    this.sleepHours,
    this.tags = const [],
    this.note,
  }) : assert(mood >= 1 && mood <= 5);

  final String day;
  final int mood;
  final int? energy;
  final double? sleepHours;
  final List<String> tags;
  final String? note;

  CheckinPoint get point =>
      CheckinPoint(mood: mood, sleepHours: sleepHours, tags: tags);

  /// The fields saved to the database, without timestamps.
  Map<String, Object> toFields() => {
    'mood': mood,
    if (energy != null) 'energy': energy!,
    if (sleepHours != null) 'sleepHours': sleepHours!,
    'tags': tags,
    if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
  };

  /// Reads a saved document. Null if it is not a valid check-in.
  static Checkin? fromFields(String day, Map<String, Object?> data) {
    final mood = data['mood'];
    if (mood is! int || mood < 1 || mood > 5) return null;
    final energy = data['energy'];
    final sleep = data['sleepHours'];
    final tags = data['tags'];
    final note = data['note'];
    return Checkin(
      day: day,
      mood: mood,
      energy: energy is int && energy >= 1 && energy <= 5 ? energy : null,
      sleepHours: sleep is num ? sleep.toDouble() : null,
      tags: tags is List ? tags.whereType<String>().toList() : const [],
      note: note is String ? note : null,
    );
  }
}

/// The `YYYY-MM-DD` day of [time] in the person's time zone.
String checkinDay(DateTime time) => journalDay(time);

DateTime _date(String day) {
  final p = day.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

int _daysBetween(String a, String b) =>
    _date(b).difference(_date(a)).inDays;

/// The last seven days ending [today], oldest first, as moods (0 = no
/// check-in that day).
List<int> weekMoods(List<Checkin> checkins, DateTime today) {
  final byDay = {for (final c in checkins) c.day: c.mood};
  final base = DateTime(today.year, today.month, today.day);
  return [
    for (var i = 6; i >= 0; i--)
      byDay[checkinDay(base.subtract(Duration(days: i)))] ?? 0,
  ];
}

/// What is shown right after saving.
class Mirror {
  const Mirror(this.title, this.detail, this.basedOn);

  /// One short line, e.g. "Third short-sleep night this week."
  final String title;

  /// One or two sentences that explain it.
  final String detail;

  /// How many check-ins it is based on.
  final int basedOn;

  bool get isPattern => basedOn >= patternAfter;
}

/// Patterns start after this many check-ins.
const patternAfter = 7;

String _ordinal(int n) => switch (n) {
  2 => 'Second',
  3 => 'Third',
  4 => 'Fourth',
  5 => 'Fifth',
  6 => 'Sixth',
  7 => 'Seventh',
  _ => '${n}th',
};

/// "a little", "about one phase", "about two phases".
String phases(double difference) {
  final a = difference.abs();
  if (a < 0.75) return 'a little';
  if (a < 1.5) return 'about one phase';
  return 'about ${a.round()} phases';
}

/// The mirror line for [today], given every saved check-in in [history]
/// (an earlier save of today is replaced by [today]).
Mirror mirrorFor(Checkin today, List<Checkin> history) {
  final byDay = {for (final c in history) c.day: c, today.day: today};
  final all = byDay.values.toList()..sort((a, b) => a.day.compareTo(b.day));
  final n = all.length;

  if (n < patternAfter) {
    final left = patternAfter - n;
    return Mirror(
      n == 1 ? 'First check-in saved.' : 'Check-in saved.',
      '$left more check-in${left == 1 ? '' : 's'} until your first pattern.',
      n,
    );
  }

  final points = [for (final c in all) c.point];

  // 1. Several heavy days in a row.
  var heavy = 0;
  String? next;
  for (final c in all.reversed) {
    if (c.mood > 2) break;
    if (next != null && _daysBetween(c.day, next) != 1) break;
    heavy++;
    next = c.day;
  }
  if (heavy >= 3) {
    return Mirror(
      '${_ordinal(heavy)} heavy day in a row.',
      "That's worth noticing. Talking to someone you trust, or to Irene, "
          'can make it a little lighter.',
      n,
    );
  }

  // 2. Short sleep, more than once this week.
  final sleep = today.sleepHours;
  if (sleep != null && sleep < shortSleepHours) {
    final shortThisWeek =
        all
            .where(
              (c) =>
                  c.sleepHours != null &&
                  c.sleepHours! < shortSleepHours &&
                  _daysBetween(c.day, today.day) < 7 &&
                  _daysBetween(c.day, today.day) >= 0,
            )
            .length;
    if (shortThisWeek >= 2) {
      final diff = const Insights().sleep(points)?.shortSleepDifference;
      return Mirror(
        '${_ordinal(shortThisWeek)} short-sleep night this week.',
        diff != null && diff <= -0.5
            ? 'After less than 6 hours of sleep, your mood is usually '
                '${phases(diff)} lower.'
            : 'Sleep and mood often move together. Your pattern will show '
                'whether they do for you.',
        n,
      );
    }
  }

  // 3. A tag that goes with a clearly different mood.
  for (final e in const Insights().tagEffects(points, minEach: 3)) {
    if (!today.tags.contains(e.tag) || e.difference.abs() < 0.5) continue;
    final label = tagLabel(e.tag);
    final lower = e.difference < 0;
    return Mirror(
      lower ? '$label days weigh on you.' : '$label days tend to lift you.',
      'On days you tag ${e.tag}, your mood is usually '
          '${phases(e.difference)} ${lower ? 'lower' : 'higher'}.',
      n,
    );
  }

  // 4. Today against the last seven check-ins.
  final before = all.where((c) => c.day != today.day).toList();
  final recent = before.sublist(before.length > 7 ? before.length - 7 : 0);
  final avg =
      recent.fold<int>(0, (s, c) => s + c.mood) / recent.length.toDouble();
  final d = today.mood - avg;
  if (d >= 1) {
    return Mirror(
      'Brighter than your week so far.',
      'Your mood is ${phases(d)} above your recent days. '
          'Notice what helped today.',
      n,
    );
  }
  if (d <= -1) {
    return Mirror(
      'A heavier day than your usual.',
      'Your mood is ${phases(d)} below your recent days. '
          'Go gently with yourself today.',
      n,
    );
  }
  return Mirror(
    'Close to your usual.',
    'Your mood is in line with your last week of check-ins.',
    n,
  );
}
