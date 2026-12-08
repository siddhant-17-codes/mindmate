import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  const insights = Insights();

  group('what works for you', () {
    test('ranks tools by shrunk average improvement, needs 3+ sessions', () {
      final sessions = [
        for (var i = 0; i < 4; i++)
          const ToolSession('breathing', 2, 4), // +2 x4
        for (var i = 0; i < 3; i++) const ToolSession('journal', 3, 4), // +1 x3
        const ToolSession('walk', 1, 5), // one lucky session: ignored
      ];
      final r = insights.toolEffects(sessions);
      expect(r.map((e) => e.tool), ['breathing', 'journal']);
      expect(r.first.meanDelta, 2.0);
      expect(r.first.score, closeTo(8 / 6, 1e-12)); // 8 / (4 + 2)
      expect(r.last.score, closeTo(3 / 5, 1e-12));
    });
  });

  group('sleep', () {
    test('needs 14 days', () {
      final pts = [
        for (var i = 0; i < 13; i++) CheckinPoint(mood: 3, sleepHours: 7),
      ];
      expect(insights.sleep(pts), isNull);
    });

    test('perfect positive relationship gives r = 1 and a short-sleep gap', () {
      final pts = [
        for (var i = 0; i < 7; i++) const CheckinPoint(mood: 2, sleepHours: 5),
        for (var i = 0; i < 7; i++) const CheckinPoint(mood: 4, sleepHours: 8),
      ];
      final s = insights.sleep(pts)!;
      expect(s.days, 14);
      expect(s.correlation, closeTo(1.0, 1e-12));
      expect(s.shortSleepDifference, closeTo(-2.0, 1e-12));
    });

    test('no variation means no insight', () {
      final pts = [
        for (var i = 0; i < 20; i++) const CheckinPoint(mood: 3, sleepHours: 7),
      ];
      expect(insights.sleep(pts), isNull);
    });
  });

  group('tags', () {
    test(
      'reports tags with enough days on both sides, biggest effect first',
      () {
        final pts = [
          for (var i = 0; i < 5; i++)
            const CheckinPoint(mood: 2, tags: ['exams']),
          for (var i = 0; i < 5; i++)
            const CheckinPoint(mood: 4, tags: ['family']),
          for (var i = 0; i < 2; i++)
            const CheckinPoint(mood: 5, tags: ['rare']),
        ];
        final r = insights.tagEffects(pts);
        expect(r.map((e) => e.tag), ['exams', 'family']);
        expect(r.first.difference, closeTo(2 - (5 * 4 + 2 * 5) / 7, 1e-12));
      },
    );
  });
}
