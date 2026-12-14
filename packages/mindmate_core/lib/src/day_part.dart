/// Parts of the day, for greetings, Auto appearance and Irene's sense of
/// time. The boundaries live in shared/time/day_parts.json too (the Worker
/// reads them); a test keeps the two in step.
enum DayPart {
  smallHours(0, 'the small hours'),
  dawn(240, 'early morning'),
  morning(420, 'morning'),
  afternoon(720, 'afternoon'),
  evening(1020, 'evening'),
  lateEvening(1260, 'late evening'),
  night(1350, 'night');

  const DayPart(this.from, this.label);

  /// Minutes after midnight when this part begins.
  final int from;
  final String label;
}

/// Day theme runs from 6:00 to 18:00 (minutes after midnight).
const dayStartMinutes = 360;
const dayEndMinutes = 1080;

DayPart dayPartAt(DateTime t) {
  final minutes = t.hour * 60 + t.minute;
  var found = DayPart.smallHours;
  for (final p in DayPart.values) {
    if (minutes >= p.from) found = p;
  }
  return found;
}

/// Whether the Day look suits this time: bright from 6 am to 6 pm.
bool isDaytime(DateTime t) {
  final minutes = t.hour * 60 + t.minute;
  return minutes >= dayStartMinutes && minutes < dayEndMinutes;
}

/// Several ways to greet in each part of the day. "Good night" is kept for
/// the end of the evening and the hours after, when people actually say it;
/// the small hours get a friendlier "night owl" instead.
const _greetings = <DayPart, List<String>>{
  DayPart.smallHours: ['Night owl', 'Still up', 'Late night'],
  DayPart.dawn: ['Early start', 'Good morning', 'Up with the sun'],
  DayPart.morning: ['Good morning', 'Morning'],
  DayPart.afternoon: ['Good afternoon', 'Afternoon'],
  DayPart.evening: ['Good evening', 'Evening'],
  DayPart.lateEvening: ['Good evening', 'Settling in', 'Quiet evening'],
  DayPart.night: ['Good night', 'Night owl', 'Winding down'],
};

/// A greeting for [t]. It changes from day to day but not within a day, so
/// the Today screen does not flicker between phrases.
String greetingAt(DateTime t) {
  final options = _greetings[dayPartAt(t)]!;
  final dayNumber =
      DateTime.utc(
        t.year,
        t.month,
        t.day,
      ).difference(DateTime.utc(2000)).inDays;
  return options[dayNumber % options.length];
}
