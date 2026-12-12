import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  test('every practice has a unique id and what it needs', () {
    final ids = practiceLibrary.map((p) => p.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    for (final p in practiceLibrary) {
      expect(p.minutes, greaterThan(0), reason: p.id);
      expect(p.description, isNotEmpty, reason: p.id);
      if (p.kind == PracticeKind.yoga) {
        expect(p.image, startsWith('assets/elements/'), reason: p.id);
        expect(p.otherName, isNotNull, reason: p.id);
        expect(p.steps, isNotEmpty, reason: p.id);
      }
    }
  });

  test('the six checked yoga poses are kept word for word', () {
    final yoga = practiceLibrary.where((p) => p.kind == PracticeKind.yoga);
    expect(yoga, hasLength(6));
    expect(
      practiceById('child_pose')!.steps.last,
      'Breathe deeply and relax your body.',
    );
    expect(
      practiceById('eagle_pose')!.benefits.first,
      'Improves balance and concentration',
    );
  });

  group('suggestion', () {
    test('what has helped comes first', () {
      final s = suggestPractice(
        effects: {'walk': (4, 1.2), 'breathing': (5, 0.4), 'stretch': (2, 2)},
        lastSleepHours: 4.5,
      );
      expect(s.practice.id, 'walk');
      expect(s.reason, 'Lifted your mood 4 times');
    });

    test('then how the person has been', () {
      expect(suggestPractice(lastSleepHours: 5.5).practice.id, 'unplug');
      expect(suggestPractice(todayMood: 1).reason, 'For a heavy day');
      expect(suggestPractice().practice.id, 'breathing');
    });
  });

  group('small steps', () {
    test('the same day gives the same step; another step moves on', () {
      final a = stepFor('2026-12-12');
      expect(stepFor('2026-12-12'), a);
      expect(stepFor('2026-12-12', swaps: 1), isNot(a));
    });

    test('a heavy day gets a gentle step', () {
      final gentle = {
        for (var i = 0; i < 7; i++) stepFor('2026-12-12', mood: 1, swaps: i),
      };
      expect(gentle, contains('Drink a glass of water by a window'));
      expect(gentle, isNot(contains('10-minute walk after a meal')));
    });

    test('every step fits the database limit', () {
      for (var i = 0; i < 20; i++) {
        expect(stepFor('2026-12-12', swaps: i).length, lessThan(stepMax));
        expect(
          stepFor('2026-12-12', mood: 2, swaps: i).length,
          lessThan(stepMax),
        );
      }
    });
  });
}
