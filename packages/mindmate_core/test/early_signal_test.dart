import 'dart:convert';
import 'dart:io';

import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

Map<int, int> parse(String moods) => {
  for (var d = 0; d < moods.length; d++)
    if (moods[d] != '.') d: int.parse(moods[d]),
};

void main() {
  const engine = EarlySignal();
  final fixtures =
      jsonDecode(
            File(
              '../../shared/analytics/early_signal_personas.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  final vectors =
      jsonDecode(
            File(
              '../../shared/analytics/early_signal_vectors.json',
            ).readAsStringSync(),
          )
          as List<dynamic>;
  final days = fixtures['days'] as int;
  final onset = fixtures['onset'] as int;
  final personas = (fixtures['personas'] as List).cast<Map<String, dynamic>>();

  group('parity with the Python reference', () {
    test('every simulated user fires exactly the same signals', () {
      var compared = 0;
      for (final p in personas) {
        final got =
            engine
                .runSeries(parse(p['moods'] as String), days)
                .map((e) => [e.$1, e.$2.id])
                .toList();
        final want =
            (p['expected'] as List).map((e) => [(e as List)[0], e[1]]).toList();
        expect(got, want, reason: '${p['kind']} seed ${p['seed']}');
        compared++;
      }
      expect(compared, 200);
    });

    test('single evaluations match baseline and spread', () {
      for (final v in vectors.cast<Map<String, dynamic>>()) {
        final p = personas.firstWhere(
          (p) => p['seed'] == v['seed'] && p['kind'] == v['kind'],
        );
        final r = engine.evaluate(parse(p['moods'] as String), v['day'] as int);
        expect(r.ready, v['state'] == 'ready');
        if (r.ready) {
          expect(r.median, closeTo((v['median'] as num).toDouble(), 1e-12));
          expect(r.spread, closeTo((v['spread'] as num).toDouble(), 1e-12));
          expect(r.signals.map((s) => s.kind.id).toList(), v['signals']);
        }
      }
    });
  });

  group('backtest quality (frozen simulated users)', () {
    double falseAlarmsPerMonth(String kind) {
      final ps = personas.where((p) => p['kind'] == kind);
      var total = 0;
      for (final p in ps) {
        total +=
            engine
                .runSeries(parse(p['moods'] as String), days)
                .where(
                  (e) => e.$2 == SignalKind.drift || e.$2 == SignalKind.drop,
                )
                .length;
      }
      return total / ps.length / (days / 30);
    }

    (double, int) detection(String kind) {
      final ps = personas.where((p) => p['kind'] == kind).toList();
      final delays = <int>[];
      for (final p in ps) {
        final hit = engine
            .runSeries(parse(p['moods'] as String), days)
            .where(
              (e) =>
                  (e.$2 == SignalKind.drift || e.$2 == SignalKind.drop) &&
                  e.$1 >= onset,
            )
            .map((e) => e.$1 - onset);
        if (hit.isNotEmpty) delays.add(hit.first);
      }
      delays.sort();
      return (delays.length / ps.length, delays[delays.length ~/ 2]);
    }

    test('stable users rarely see a false alert', () {
      expect(falseAlarmsPerMonth('stable'), lessThan(0.2));
      expect(falseAlarmsPerMonth('weekly'), lessThan(0.2));
      expect(falseAlarmsPerMonth('irregular'), lessThan(0.2));
    });

    test('sudden drops are caught within a week', () {
      final (rate, median) = detection('drop');
      expect(rate, greaterThanOrEqualTo(0.95));
      expect(median, lessThanOrEqualTo(7));
    });

    test('gradual declines are caught within about three weeks', () {
      final (rate, median) = detection('decline');
      expect(rate, greaterThanOrEqualTo(0.85));
      expect(median, lessThanOrEqualTo(21));
    });
  });

  group('behaviour', () {
    Map<int, int> steady(int days, int mood) => {
      for (var d = 0; d < days; d++) d: mood,
    };

    test('stays in learning mode until there is a baseline', () {
      final r = engine.evaluate(steady(12, 4), 11);
      expect(r.ready, isFalse);
    });

    test(
      'a clear slide below a steady normal raises a drift with its numbers',
      () {
        final moods = steady(40, 4)
          ..addAll({for (var d = 40; d < 47; d++) d: 2});
        final r = engine.evaluate(moods, 46);
        final drift = r.signals.firstWhere((s) => s.kind == SignalKind.drift);
        expect(drift.numbers['lowDays'], 7);
        expect(drift.level, SignalLevel.suggestCircle);
        expect(drift.reason, contains('7 of your last 7'));
      },
    );

    test('a regular user going quiet gets a gentle missed nudge', () {
      final moods = steady(40, 4);
      final r = engine.evaluate(moods, 43);
      expect(r.signals.map((s) => s.kind), contains(SignalKind.missed));
    });

    test('a PHQ-9 rise of 5+ to 15 or more suggests the trusted circle', () {
      final r = engine.evaluate(steady(40, 4), 39, screeningScores: [9, 16]);
      final s = r.signals.firstWhere((s) => s.kind == SignalKind.screeningRise);
      expect(s.level, SignalLevel.suggestCircle);
    });

    test('cooldown stops the same signal repeating every day', () {
      final moods = steady(40, 4)..addAll({for (var d = 40; d < 60; d++) d: 1});
      final fired =
          engine
              .runSeries(moods, 60)
              .where((e) => e.$2 == SignalKind.drift)
              .toList();
      for (var i = 1; i < fired.length; i++) {
        expect(fired[i].$1 - fired[i - 1].$1, greaterThanOrEqualTo(5));
      }
      expect(fired, isNotEmpty);
    });

    test('ids match the Firestore rules', () {
      expect(SignalKind.values.map((k) => k.id), [
        'drift',
        'drop',
        'missed',
        'screening_rise',
      ]);
      expect(SignalLevel.values.map((l) => l.id), ['gentle', 'suggest_circle']);
    });
  });
}
