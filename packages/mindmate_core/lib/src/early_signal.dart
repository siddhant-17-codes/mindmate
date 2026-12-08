/// Early Signal: notices when someone drifts below their own normal.
///
/// A line-for-line port of tools/early_signal_sim/signal_ref.py. The shared
/// fixtures in shared/analytics/ make the test suite fail if the two ever
/// disagree. Everything is deterministic and explainable: each signal carries
/// the numbers behind it so the app can answer "why am I seeing this?".
library;

/// Tuned on simulated users (see tools/early_signal_sim/README.md).
class EarlySignalConfig {
  const EarlySignalConfig();

  final int baselineDays = 28;
  final int recentDays = 7;
  final int minBaseline = 10;
  final int minRecent = 4;
  final double spreadFloor = 0.8;
  final double lowZ = -1.0;
  final int driftLowDays = 4;
  final double ewmaAlpha = 0.3;
  final double driftEwmaZ = -1.0;
  final double dropZ = -2.5;
  final int missedRun = 3;
  final double missedHabit = 0.7;
  final int risePoints = 5;
  final int cooldownDays = 5;
  final int confirmDays = 2;
}

enum SignalKind { drift, drop, missed, screeningRise }

enum SignalLevel { gentle, suggestCircle }

extension SignalKindId on SignalKind {
  /// Firestore value, matching firestore.rules.
  String get id => switch (this) {
    SignalKind.drift => 'drift',
    SignalKind.drop => 'drop',
    SignalKind.missed => 'missed',
    SignalKind.screeningRise => 'screening_rise',
  };
}

extension SignalLevelId on SignalLevel {
  String get id => this == SignalLevel.gentle ? 'gentle' : 'suggest_circle';
}

class Signal {
  const Signal(this.kind, this.level, this.reason, {this.numbers = const {}});

  final SignalKind kind;
  final SignalLevel level;

  /// Plain-language explanation shown under "why am I seeing this?".
  final String reason;

  /// The figures behind the reason, for charts and tests.
  final Map<String, num> numbers;

  @override
  String toString() => 'Signal(${kind.id}, ${level.id}: $reason)';
}

class SignalReport {
  const SignalReport.learning(this.baselineCheckins)
    : ready = false,
      median = null,
      spread = null,
      signals = const [];

  const SignalReport.ready({
    required this.median,
    required this.spread,
    required this.signals,
    required this.baselineCheckins,
  }) : ready = true;

  /// False until there are enough check-ins to know "your normal".
  final bool ready;
  final double? median;
  final double? spread;
  final List<Signal> signals;
  final int baselineCheckins;
}

double? _median(List<double> xs) {
  if (xs.isEmpty) return null;
  final s = [...xs]..sort();
  final n = s.length;
  return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
}

/// Evaluates mood check-ins keyed by day number (any consecutive integer
/// day index, e.g. days since epoch) as of [today].
class EarlySignal {
  const EarlySignal([this.config = const EarlySignalConfig()]);

  final EarlySignalConfig config;

  SignalReport evaluate(
    Map<int, int> moodByDay,
    int today, {
    List<int> screeningScores = const [],
  }) {
    final c = config;
    final base = <double>[
      for (
        var d = today - c.recentDays - c.baselineDays + 1;
        d <= today - c.recentDays;
        d++
      )
        if (moodByDay.containsKey(d)) moodByDay[d]!.toDouble(),
    ];
    final recent = <double>[
      for (var d = today - c.recentDays + 1; d <= today; d++)
        if (moodByDay.containsKey(d)) moodByDay[d]!.toDouble(),
    ];
    if (base.length < c.minBaseline) return SignalReport.learning(base.length);

    final med = _median(base)!;
    final spread = _spreadOf(base, med);
    final signals = <Signal>[];

    // Drift: several low days and a low smoothed trend.
    if (recent.length >= c.minRecent) {
      var low = 0;
      for (final m in recent) {
        if ((m - med) / spread <= c.lowZ) low++;
      }
      double? e;
      for (final m in recent) {
        e = e == null ? m : c.ewmaAlpha * m + (1 - c.ewmaAlpha) * e;
      }
      final ez = (e! - med) / spread;
      if (low >= c.driftLowDays && ez <= c.driftEwmaZ) {
        signals.add(
          Signal(
            SignalKind.drift,
            low >= 6 ? SignalLevel.suggestCircle : SignalLevel.gentle,
            'Your mood has been below your usual on $low of your last '
            '${recent.length} check-ins.',
            numbers: {'lowDays': low, 'checkins': recent.length, 'usual': med},
          ),
        );
      }
    }

    // Drop: the last three days together are far below normal.
    final last3 = <double>[
      for (var d = today - 2; d <= today; d++)
        if (moodByDay.containsKey(d)) moodByDay[d]!.toDouble(),
    ];
    if (last3.length == 3) {
      final mean = (last3[0] + last3[1] + last3[2]) / 3;
      if ((mean - med) / spread <= c.dropZ) {
        signals.add(
          Signal(
            SignalKind.drop,
            SignalLevel.gentle,
            'The last three days have been much lower than your usual.',
            numbers: {'recentAverage': mean, 'usual': med},
          ),
        );
      }
    }

    // Missed: someone who usually checks in has gone quiet.
    final habit = base.length / c.baselineDays;
    var run = 0;
    for (var d = today; d > today - c.recentDays; d--) {
      if (moodByDay.containsKey(d)) break;
      run++;
    }
    if (habit >= c.missedHabit && run >= c.missedRun) {
      signals.add(
        Signal(
          SignalKind.missed,
          SignalLevel.gentle,
          'You usually check in most days, and it has been $run days.',
          numbers: {'daysQuiet': run},
        ),
      );
    }

    // Screening rise: PHQ-9 up by a clinically meaningful amount.
    final n = screeningScores.length;
    if (n >= 2 &&
        screeningScores[n - 1] - screeningScores[n - 2] >= c.risePoints) {
      final latest = screeningScores[n - 1];
      signals.add(
        Signal(
          SignalKind.screeningRise,
          latest >= 15 ? SignalLevel.suggestCircle : SignalLevel.gentle,
          'Your latest screening score rose from ${screeningScores[n - 2]} '
          'to $latest.',
          numbers: {'previous': screeningScores[n - 2], 'latest': latest},
        ),
      );
    }

    return SignalReport.ready(
      median: med,
      spread: spread,
      signals: signals,
      baselineCheckins: base.length,
    );
  }

  double _spreadOf(List<double> xs, double med) {
    final mad = _median([for (final x in xs) (x - med).abs()])!;
    final s = 1.4826 * mad;
    return s > config.spreadFloor ? s : config.spreadFloor;
  }

  /// Drift fires only if it also held on the previous day(s).
  bool driftConfirmed(
    Map<int, int> moodByDay,
    int today, {
    List<int> screeningScores = const [],
  }) {
    for (var back = 0; back < config.confirmDays; back++) {
      final r = evaluate(
        moodByDay,
        today - back,
        screeningScores: screeningScores,
      );
      if (!r.signals.any((s) => s.kind == SignalKind.drift)) return false;
    }
    return true;
  }

  /// Signals that should actually be shown today, given when each kind was
  /// last shown (cooldown) and drift confirmation.
  List<Signal> due(
    Map<int, int> moodByDay,
    int today, {
    List<int> screeningScores = const [],
    Map<SignalKind, int> lastShown = const {},
  }) {
    final report = evaluate(moodByDay, today, screeningScores: screeningScores);
    return [
      for (final s in report.signals)
        if (!(s.kind == SignalKind.drift &&
                !driftConfirmed(
                  moodByDay,
                  today,
                  screeningScores: screeningScores,
                )) &&
            today - (lastShown[s.kind] ?? -999) >= config.cooldownDays)
          s,
    ];
  }

  /// Simulates daily evaluation over [days] days; used by backtests.
  List<(int, SignalKind)> runSeries(Map<int, int> moodByDay, int days) {
    final fired = <(int, SignalKind)>[];
    final last = <SignalKind, int>{};
    for (var t = 0; t < days; t++) {
      for (final s in due(moodByDay, t, lastShown: last)) {
        fired.add((t, s.kind));
        last[s.kind] = t;
      }
    }
    return fired;
  }
}
