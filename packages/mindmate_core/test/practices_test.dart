import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  test('every practice has a unique id and what its kind needs', () {
    final ids = practiceLibrary.map((p) => p.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    for (final p in practiceLibrary) {
      expect(p.goals, isNotEmpty, reason: p.id);
      expect(p.seconds, greaterThan(0), reason: p.id);
      expect(p.description, isNotEmpty, reason: p.id);
      expect(p.id.length, lessThanOrEqualTo(40), reason: 'database limit');
      switch (p.kind) {
        case PracticeKind.yoga:
          expect(p.otherName, isNotNull, reason: p.id);
          expect(p.steps, isNotEmpty, reason: p.id);
          expect(p.benefits, isNotEmpty, reason: p.id);
          expect(p.holdSeconds, greaterThan(0), reason: p.id);
        case PracticeKind.breathing:
          expect(() => breathPattern(p.pattern!), returnsNormally);
        case PracticeKind.sound:
          expect(p.sound, isNotNull, reason: p.id);
        case PracticeKind.flow:
          expect(p.flow, isNotEmpty, reason: p.id);
          for (final s in p.flow) {
            expect(
              practiceById(s.pose)?.kind,
              PracticeKind.yoga,
              reason: '${p.id}: ${s.pose}',
            );
          }
        case PracticeKind.quiet ||
            PracticeKind.journal ||
            PracticeKind.smallAct:
          break;
      }
    }
  });

  test('every section has practices, and only small acts have no player', () {
    for (final s in PracticeSection.values) {
      expect(practicesIn(s), isNotEmpty, reason: s.name);
    }
    expect(practicesIn(PracticeSection.move).length, greaterThanOrEqualTo(17));
    expect(
      practiceLibrary.where((p) => p.kind == PracticeKind.yoga),
      hasLength(14),
    );
    expect(PracticeKind.smallAct.guided, isFalse);
    expect(PracticeKind.sound.guided, isTrue);
  });

  test('the six checked yoga poses are kept word for word', () {
    expect(
      practiceById('child_pose')!.steps.last,
      'Breathe deeply and relax your body.',
    );
    expect(
      practiceById('eagle_pose')!.benefits.first,
      'Improves balance and concentration',
    );
    expect(practiceById('warrior_pose')!.otherName, 'Virabhadrasana I');
  });

  test('durations read naturally', () {
    expect(practiceById('plank_pose')!.durationLabel, '20 sec');
    expect(practiceById('warrior_pose')!.durationLabel, '1 min');
    expect(practiceById('wind_down')!.durationLabel, '7 min');
    expect(practiceById('detox')!.durationLabel, '1 hour');
  });

  test('every feel plan has three practices', () {
    for (final g in PracticeGoal.values) {
      final plan = feelPlan(g);
      expect(plan.items, hasLength(3), reason: g.name);
      expect(plan.seconds, greaterThan(0));
    }
    // The rain plays on as you fall asleep; it is not part of the time.
    expect(feelPlan(PracticeGoal.sleep).seconds, 12 * 60);
  });

  group('breathing', () {
    test('slow breathing is six breaths a minute, easier is faster', () {
      final p = breathPattern('slow_breathing');
      expect(p.perMinute(), 6);
      expect(p.perMinute(easy: true), 7.5);
    });

    test('the calm sigh breathes out longer than it breathes in', () {
      final steps = breathPattern('calm_sigh').steps;
      final inSec = steps
          .where((s) => s.move != BreathMove.exhale)
          .fold<double>(0, (a, s) => a + s.seconds);
      final outSec = steps
          .where((s) => s.move == BreathMove.exhale)
          .fold<double>(0, (a, s) => a + s.seconds);
      expect(outSec, greaterThan(inSec));
      expect(breathPattern('calm_sigh').source, contains('2023'));
    });

    test('the moon grows in, stays on a hold, shrinks out', () {
      final box = breathPattern('box_breathing').steps;
      expect(lungsAt(box, 0), closeTo(0, 0.01));
      expect(lungsAt(box, 4), closeTo(0.8, 0.01));
      expect(lungsAt(box, 6), closeTo(0.8, 0.01)); // holding
      expect(lungsAt(box, 12), closeTo(0, 0.01));
      expect(breathAt(box, 5).$1, 1);
      expect(breathAt(box, 17).$1, 0); // the next breath
    });

    test('box breathing is marked as harder', () {
      expect(breathPattern('box_breathing').harder, isTrue);
      expect(breathPattern('calm_sigh').harder, isFalse);
    });
  });

  group('suggestion', () {
    test('what has helped comes first, but never a small act', () {
      final s = suggestPractice(
        effects: {
          'walk': (6, 1.5),
          'calm_sigh': (4, 0.8),
          'sound_rain': (5, 0.4),
        },
        lastSleepHours: 4.5,
      );
      expect(s.practice.id, 'calm_sigh');
      expect(s.reason, 'Helped you 4 times');
    });

    test('then how the person has been, then the time of day', () {
      expect(suggestPractice(todayMood: 1).reason, 'For a heavy day');
      expect(suggestPractice(hour: 22).practice.id, 'wind_down');
      expect(
        suggestPractice(lastSleepHours: 5.5, hour: 14).practice.id,
        'slow_breathing',
      );
      expect(suggestPractice(hour: 7).practice.id, 'morning_flow');
      expect(suggestPractice(hour: 15).practice.id, 'calm_sigh');
    });

    test('a suggestion always has a player', () {
      for (final h in List.generate(24, (i) => i)) {
        expect(suggestPractice(hour: h).practice.kind.guided, isTrue);
      }
    });
  });

  test('mood change is saved as -1, 0 or 1', () {
    expect(MoodChange.values.map((c) => c.value), [-1, 0, 1]);
  });

  group('small steps', () {
    test('there are about forty, in six kinds', () {
      expect(stepCount, greaterThanOrEqualTo(40));
      expect(stepLibrary.keys, hasLength(6));
    });

    test('the same day gives the same step; another step moves on', () {
      final a = stepFor('2026-12-12');
      expect(stepFor('2026-12-12'), a);
      expect(stepFor('2026-12-12', swaps: 1), isNot(a));
      expect(stepFor('2026-12-13'), isNot(a));
    });

    test('a week of days gives a week of different steps', () {
      final week = {for (var d = 10; d < 17; d++) stepFor('2026-12-$d')};
      expect(week, hasLength(7));
    });

    test('a heavy day gets a gentle step', () {
      final gentle = {
        for (var i = 0; i < gentleSteps.length; i++)
          stepFor('2026-12-12', mood: 1, swaps: i),
      };
      expect(gentle, contains('Drink a glass of water by a window'));
      expect(gentle, isNot(contains('10-minute walk after a meal')));
    });

    test('every step fits the database limit', () {
      for (final s in [
        ...stepLibrary.values.expand((l) => l),
        ...gentleSteps,
      ]) {
        expect(s.length, lessThan(stepMax), reason: s);
      }
    });
  });
}
