import 'dart:convert';
import 'dart:io';

import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  final shared =
      jsonDecode(File('../../shared/time/day_parts.json').readAsStringSync())
          as Map<String, dynamic>;

  test('boundaries match the table the Worker reads', () {
    final parts = shared['parts'] as List;
    expect(parts.length, DayPart.values.length);
    for (final raw in parts) {
      final p = raw as Map<String, dynamic>;
      final part = DayPart.values.byName(p['id'] as String);
      expect(part.from, p['from'], reason: part.name);
      expect(part.label, p['label'], reason: part.name);
    }
    expect(dayStartMinutes, shared['dayStart']);
    expect(dayEndMinutes, shared['dayEnd']);
  });

  DateTime at(int h, [int m = 0]) => DateTime(2026, 12, 14, h, m);

  test('every minute of the day belongs to one part, in order', () {
    expect(dayPartAt(at(0)), DayPart.smallHours);
    expect(dayPartAt(at(3, 59)), DayPart.smallHours);
    expect(dayPartAt(at(4)), DayPart.dawn);
    expect(dayPartAt(at(6, 59)), DayPart.dawn);
    expect(dayPartAt(at(7)), DayPart.morning);
    expect(dayPartAt(at(12)), DayPart.afternoon);
    expect(dayPartAt(at(17)), DayPart.evening);
    expect(dayPartAt(at(20, 59)), DayPart.evening);
    expect(dayPartAt(at(21)), DayPart.lateEvening);
    expect(dayPartAt(at(22, 29)), DayPart.lateEvening);
    expect(dayPartAt(at(22, 30)), DayPart.night);
    expect(dayPartAt(at(23, 59)), DayPart.night);
  });

  test('Auto look: Day from 6 am to 6 pm, Night otherwise', () {
    expect(isDaytime(at(5, 59)), isFalse);
    expect(isDaytime(at(6)), isTrue);
    expect(isDaytime(at(17, 59)), isTrue);
    expect(isDaytime(at(18)), isFalse);
    expect(isDaytime(at(0)), isFalse);
  });

  test('"Good night" is only for the end of the evening', () {
    final seen = <String>{};
    for (var day = 0; day < 30; day++) {
      for (final h in [0, 2, 5, 9, 14, 19, 21]) {
        seen.add('$h:${greetingAt(DateTime(2026, 12, 1 + day, h))}');
      }
    }
    expect(seen.where((g) => g.endsWith('Good night')), isEmpty);
    var night = <String>{};
    for (var day = 0; day < 30; day++) {
      night.add(greetingAt(DateTime(2026, 12, 1 + day, 23)));
    }
    expect(night, containsAll(['Good night', 'Night owl']));
  });

  test('a greeting is steady through a day and varies across days', () {
    expect(greetingAt(at(23, 5)), greetingAt(at(23, 50)));
    final week = {
      for (var d = 0; d < 7; d++) greetingAt(DateTime(2026, 12, 1 + d, 2)),
    };
    expect(week.length, greaterThan(1));
  });

  test('the small hours greet like a night owl', () {
    for (var d = 0; d < 10; d++) {
      expect([
        'Night owl',
        'Still up',
        'Late night',
      ], contains(greetingAt(DateTime(2026, 12, 1 + d, 2, 30))));
    }
  });
}
