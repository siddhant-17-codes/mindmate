import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

String _day(int n) => checkinDay(DateTime(2026, 12, 1).add(Duration(days: n)));

Checkin _c(int n, int mood, {double? sleep, List<String> tags = const []}) =>
    Checkin(day: _day(n), mood: mood, sleepHours: sleep, tags: tags);

void main() {
  group('Checkin fields', () {
    test('saves only what was given, note trimmed', () {
      final c = Checkin(
        day: '2026-12-12',
        mood: 3,
        energy: 2,
        sleepHours: 6.5,
        tags: const ['work'],
        note: '  long day  ',
      );
      expect(c.toFields(), {
        'mood': 3,
        'energy': 2,
        'sleepHours': 6.5,
        'tags': ['work'],
        'note': 'long day',
      });
      expect(const Checkin(day: '2026-12-12', mood: 1, note: '  ').toFields(), {
        'mood': 1,
        'tags': <String>[],
      });
    });

    test('reads back a saved document and rejects a broken one', () {
      final c =
          Checkin.fromFields('2026-12-12', {
            'mood': 4,
            'energy': 9,
            'sleepHours': 7,
            'tags': ['family', 3],
            'source': 'tap',
          })!;
      expect(c.mood, 4);
      expect(c.energy, isNull);
      expect(c.sleepHours, 7.0);
      expect(c.tags, ['family']);
      expect(Checkin.fromFields('2026-12-12', {'mood': 0}), isNull);
      expect(Checkin.fromFields('2026-12-12', {}), isNull);
    });
  });

  test('sleep choices map hours both ways', () {
    for (var i = 0; i < sleepChoices.length; i++) {
      expect(sleepChoiceFor(sleepChoices[i].hours), i);
    }
    expect(sleepChoiceFor(3), 0);
    expect(sleepChoiceFor(11), 4);
    expect(sleepChoiceFor(null), isNull);
  });

  test('week moods: oldest first, 0 for missed days', () {
    final today = DateTime(2026, 12, 8);
    final moods = weekMoods([_c(7, 4), _c(5, 2), _c(0, 1)], today);
    expect(moods, [0, 0, 0, 0, 2, 0, 4]);
  });

  group('mirror', () {
    test('counts down until the first pattern', () {
      final first = mirrorFor(_c(0, 3), []);
      expect(first.title, 'First check-in saved.');
      expect(first.detail, '6 more check-ins until your first pattern.');
      expect(first.isPattern, isFalse);

      final history = [for (var i = 0; i < 5; i++) _c(i, 3)];
      expect(
        mirrorFor(_c(5, 3), history).detail,
        '1 more check-in until your first pattern.',
      );
    });

    test('saving today again does not count twice', () {
      final history = [_c(0, 3), _c(1, 2)];
      expect(mirrorFor(_c(1, 4), history).basedOn, 2);
    });

    test('names a run of heavy days', () {
      final history = [for (var i = 0; i < 6; i++) _c(i, i < 4 ? 4 : 2)];
      final m = mirrorFor(_c(6, 1), history);
      expect(m.title, 'Third heavy day in a row.');
      expect(m.isPattern, isTrue);
    });

    test('a gap breaks the heavy run', () {
      final history = [
        for (var i = 0; i < 5; i++) _c(i, 4),
        _c(5, 2),
        _c(7, 2),
      ];
      expect(mirrorFor(_c(8, 2), history).title, isNot(contains('in a row')));
    });

    test('short sleep this week, with the measured difference', () {
      // 16 days with sleep; short nights (days 0-5 and 14) are one lower.
      final history = [
        for (var i = 0; i < 16; i++)
          i <= 5 || i == 14 ? _c(i, 3, sleep: 5.5) : _c(i, 4, sleep: 7.5),
      ];
      final m = mirrorFor(_c(16, 3, sleep: 4.5), history);
      expect(m.title, 'Second short-sleep night this week.');
      expect(m.detail, contains('about one phase lower'));
    });

    test('short sleep without enough data stays general', () {
      final history = [
        for (var i = 0; i < 6; i++) _c(i, 3, sleep: i == 5 ? 5.5 : 7.5),
      ];
      final m = mirrorFor(_c(6, 3, sleep: 4.5), history);
      expect(m.title, 'Second short-sleep night this week.');
      expect(m.detail, contains('Your pattern will show'));
    });

    test('a tag that goes with lower mood', () {
      final history = [
        for (var i = 0; i < 8; i++)
          i < 4 ? _c(i, 2, tags: ['exams']) : _c(i, 4),
      ];
      final m = mirrorFor(_c(8, 3, tags: ['exams']), history);
      expect(m.title, 'Exams days weigh on you.');
      expect(m.detail, contains('lower'));
    });

    test('compares today with recent days', () {
      final steady = [for (var i = 0; i < 7; i++) _c(i, 3)];
      expect(
        mirrorFor(_c(7, 5), steady).title,
        'Brighter than your week so far.',
      );
      expect(mirrorFor(_c(7, 3), steady).title, 'Close to your usual.');
      final good = [for (var i = 0; i < 7; i++) _c(i, 4)];
      expect(mirrorFor(_c(7, 2), good).title, 'A heavier day than your usual.');
    });
  });

  test('phases wording', () {
    expect(phases(0.4), 'a little');
    expect(phases(-1.1), 'about one phase');
    expect(phases(2.2), 'about 2 phases');
  });
}
