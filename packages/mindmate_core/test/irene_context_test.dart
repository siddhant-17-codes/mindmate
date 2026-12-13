import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  final today = DateTime(2026, 12, 13, 18);
  String day(int back) => checkinDay(today.subtract(Duration(days: back)));
  Checkin c(
    int back,
    int mood, {
    double? sleep,
    List<String> tags = const [],
    String? note,
  }) => Checkin(
    day: day(back),
    mood: mood,
    sleepHours: sleep,
    tags: tags,
    note: note,
  );

  test('nothing recent: nothing to share', () {
    expect(ireneContextSummary([], today), isNull);
    expect(ireneContextSummary([c(9, 2)], today), isNull);
  });

  test('a low week after a better one, with short sleep and tags', () {
    final s =
        ireneContextSummary([
          c(0, 2, sleep: 5, tags: ['exams']),
          c(1, 1, sleep: 5.5, tags: ['exams', 'family']),
          c(2, 2, sleep: 6, tags: ['family']),
          c(8, 4),
          c(9, 4),
        ], today)!;
    expect(s, contains('3 check-ins in the last 7 days.'));
    expect(s, contains('Mood mostly low, lower than the week before.'));
    expect(s, contains('Sleep about 5.5 hours a night.'));
    expect(s, contains('Low days were often tagged'));
    expect(s, contains('exams'));
  });

  test('one check-in: no trend, no sleep claim', () {
    final s = ireneContextSummary([c(0, 4, sleep: 8)], today)!;
    expect(s, '1 check-in in the last 7 days. Mood mostly good.');
  });

  test('notes are never included', () {
    final s =
        ireneContextSummary([
          c(0, 2, note: 'secret thing'),
          c(1, 2, note: 'secret thing'),
        ], today)!;
    expect(s, isNot(contains('secret')));
  });
}
