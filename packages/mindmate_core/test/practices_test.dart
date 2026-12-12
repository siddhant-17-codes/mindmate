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
          expect(p.steps, isNotEmpty, reason: p.id);
          expect(p.benefits, isNotEmpty, reason: p.id);
          expect(p.holdSeconds, greaterThan(0), reason: p.id);
        case PracticeKind.breathing:
          expect(() => breathPattern(p.pattern!), returnsNormally);
        case PracticeKind.flow:
          expect(p.flow, isNotEmpty, reason: p.id);
          for (final s in p.flow) {
            expect(
              practiceById(s.pose)?.kind,
              PracticeKind.yoga,
              reason: '${p.id}: ${s.pose}',
            );
          }
        case PracticeKind.quiet || PracticeKind.journal:
          break;
      }
    }
  });

  test('every section has practices; fifteen poses, four of them moving', () {
    for (final s in PracticeSection.values) {
      expect(practicesIn(s), isNotEmpty, reason: s.name);
    }
    final yoga = practiceLibrary.where((p) => p.kind == PracticeKind.yoga);
    expect(yoga, hasLength(15));
    expect(
      yoga.where((p) => p.moves).map((p) => p.id),
      unorderedEquals(['cat_cow', 'bridge', 'neck_release', 'side_bend']),
    );
  });

  test('the checked yoga poses are kept word for word', () {
    expect(
      practiceById('child_pose')!.steps.last,
      'Breathe deeply and relax your body.',
    );
    expect(practiceById('warrior_pose')!.otherName, 'Virabhadrasana I');
  });

  test('durations read naturally', () {
    expect(practiceById('seated_twist')!.durationLabel, '1 min');
    expect(practiceById('chest_opener')!.durationLabel, '40 sec');
    expect(practiceById('wind_down')!.durationLabel, '7 min');
  });

  group('moments', () {
    test('eight moments, each a few real steps', () {
      expect(moments, hasLength(8));
      expect(moments.map((m) => m.id).toSet(), hasLength(8));
      for (final m in moments) {
        expect(m.steps.length, inInclusiveRange(2, 5), reason: m.id);
        expect(m.seconds, inInclusiveRange(150, 420), reason: m.id);
        expect(m.why, isNotEmpty);
        expect(m.sessionId.length, lessThanOrEqualTo(40));
        if (m.track case final t?) expect(trackById(t), isNotNull, reason: t);
        if (m.layer case final l?) expect(layerById(l), isNotNull, reason: l);
        for (final s in m.steps) {
          switch (s.kind) {
            case MomentStepKind.breathe:
              expect(() => breathPattern(s.pattern!), returnsNormally);
            case MomentStepKind.move:
              expect(practiceById(s.pose!)?.kind, PracticeKind.yoga);
            case MomentStepKind.ground ||
                MomentStepKind.write ||
                MomentStepKind.rest:
              expect(s.lines, isNotEmpty, reason: '${m.id} ${s.title}');
          }
        }
      }
    });

    test('panic shows the way to urgent help', () {
      expect(momentById('panic')!.urgent, isTrue);
      expect(moments.where((m) => m.urgent), hasLength(1));
    });

    test('the moment for now follows the hour and the day', () {
      expect(momentForNow(hour: 23)!.id, 'cant_sleep');
      expect(momentForNow(hour: 2)!.id, 'cant_sleep');
      expect(momentForNow(hour: 19, todayMood: 1)!.id, 'feeling_low');
      expect(momentForNow(hour: 11)!.id, 'cant_focus');
      expect(momentForNow(hour: 19), isNull);
      expect(momentById('moment_angry')!.title, 'Angry');
    });
  });

  group('music', () {
    test('ten tracks in four moods, six nature layers', () {
      expect(tracks, hasLength(10));
      expect(tracks.map((t) => t.id).toSet(), hasLength(10));
      for (final m in MusicMood.values) {
        expect(tracks.where((t) => t.mood == m), isNotEmpty, reason: m.name);
      }
      expect(natureLayers, hasLength(6));
      expect(trackById('open_sky')!.lengthLabel, '2:13');
    });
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

  group('what works', () {
    test('ranks by average change, then by times better', () {
      final w = whatWorks({
        'calm_sigh': (4, 0.8),
        'moment_cant_sleep': (2, 1.0),
        'cobra': (3, 0.8),
        'quiet': (1, -0.2),
      });
      expect(w.map((e) => e.$1), ['moment_cant_sleep', 'calm_sigh', 'cobra']);
      expect(whatWorks(const {}), isEmpty);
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
