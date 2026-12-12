/// Breathing patterns for guided breathing. Each has a normal pace and an
/// easier one, and a short, honest note on why it works.
library;

import 'dart:math' as math;

enum BreathMove { inhale, topUp, hold, exhale }

class BreathStep {
  const BreathStep(this.move, this.seconds);
  final BreathMove move;
  final double seconds;
}

class BreathPattern {
  const BreathPattern({
    required this.id,
    required this.name,
    required this.summary,
    required this.steps,
    required this.easier,
    required this.why,
    this.source,
    this.harder = false,
  });

  final String id;
  final String name;

  /// One line, e.g. "4 in · 6 out".
  final String summary;
  final List<BreathStep> steps;

  /// The same pattern at a gentler pace.
  final List<BreathStep> easier;

  /// Why it works, in plain words.
  final String why;

  /// Where the evidence comes from, when there is a study to name.
  final String? source;

  /// Holds make it harder for beginners.
  final bool harder;

  List<BreathStep> stepsFor({bool easy = false}) => easy ? easier : steps;

  /// Seconds for one breath.
  double cycleSeconds({bool easy = false}) =>
      stepsFor(easy: easy).fold(0, (a, s) => a + s.seconds);

  /// Breaths a minute, rounded to one decimal.
  double perMinute({bool easy = false}) =>
      (600 / cycleSeconds(easy: easy)).round() / 10;
}

extension BreathHowTo on BreathPattern {
  /// One line to read before starting.
  String get howTo => switch (id) {
    'calm_sigh' =>
      'Follow the moon. Breathe in through your nose, sip a little more '
          'air, then let it all out slowly through your mouth.',
    'box_breathing' =>
      'Follow the moon and the count: in, hold, out, hold. If a hold is '
          'too long, switch on Easier pace.',
    _ =>
      'Follow the moon: it grows as you breathe in and shrinks as you '
          'breathe out. Close your eyes if you like; the sound of the breath will guide you.',
  };
}

/// What to say for each move.
String breathLabel(BreathMove m, String patternId) => switch (m) {
  BreathMove.inhale =>
    patternId == 'calm_sigh' ? 'Breathe in through your nose' : 'Breathe in',
  BreathMove.topUp => 'A little more air',
  BreathMove.hold => 'Hold gently',
  BreathMove.exhale =>
    patternId == 'calm_sigh' ? 'Slowly out through your mouth' : 'Breathe out',
};

/// Shown with every pattern.
const breathCaution =
    'If you feel dizzy or short of air, stop and breathe normally.';

const breathPatterns = <BreathPattern>[
  BreathPattern(
    id: 'calm_sigh',
    name: 'Calm sigh',
    summary: '2 breaths in · long breath out',
    steps: [
      BreathStep(BreathMove.inhale, 2),
      BreathStep(BreathMove.topUp, 1),
      BreathStep(BreathMove.exhale, 6),
    ],
    easier: [
      BreathStep(BreathMove.inhale, 1.5),
      BreathStep(BreathMove.topUp, 1),
      BreathStep(BreathMove.exhale, 4.5),
    ],
    why:
        'A deep breath in, a short extra sip of air, then a long, slow '
        'breath out. The long out-breath is what calms you: it slows your '
        'heart and tells your body it is safe. In a month-long study, five '
        'minutes a day of this lifted mood more than mindfulness meditation '
        'did, and more than box breathing.',
    source: 'Balban et al., Cell Reports Medicine, 2023',
  ),
  BreathPattern(
    id: 'slow_breathing',
    name: 'Slow breathing',
    summary: '4 in · 6 out',
    steps: [BreathStep(BreathMove.inhale, 4), BreathStep(BreathMove.exhale, 6)],
    easier: [
      BreathStep(BreathMove.inhale, 3),
      BreathStep(BreathMove.exhale, 5),
    ],
    why:
        'About six breaths a minute, breathing out a little longer than in. '
        'At this pace your heartbeat and breathing fall into step, which '
        'studies link to a calmer body. Six a minute can feel like too '
        'little air at first: start with Easier and slow down over days.',
    source: 'Steffen et al., Frontiers in Public Health, 2017',
  ),
  BreathPattern(
    id: 'box_breathing',
    name: 'Box breathing',
    summary: '4 in · 4 hold · 4 out · 4 hold',
    harder: true,
    steps: [
      BreathStep(BreathMove.inhale, 4),
      BreathStep(BreathMove.hold, 4),
      BreathStep(BreathMove.exhale, 4),
      BreathStep(BreathMove.hold, 4),
    ],
    easier: [
      BreathStep(BreathMove.inhale, 3),
      BreathStep(BreathMove.hold, 2),
      BreathStep(BreathMove.exhale, 3),
      BreathStep(BreathMove.hold, 2),
    ],
    why:
        'Equal counts in, hold, out and hold, like the four sides of a box. '
        'Counting gives a busy mind one simple thing to do, which helps you '
        'focus. The holds are hard at first: if they feel tight, use Easier '
        'or try Calm sigh instead.',
  ),
];

BreathPattern breathPattern(String id) =>
    breathPatterns.firstWhere((p) => p.id == id);

/// Where in a breathing session [elapsed] seconds falls: the step index and
/// how far through that step (0–1).
(int step, double progress) breathAt(List<BreathStep> steps, double elapsed) {
  final cycle = steps.fold<double>(0, (a, s) => a + s.seconds);
  var t = elapsed % cycle;
  for (var i = 0; i < steps.length; i++) {
    if (t < steps[i].seconds) return (i, t / steps[i].seconds);
    t -= steps[i].seconds;
  }
  return (steps.length - 1, 1);
}

/// How full the lungs are (0–1) at [elapsed]: grows on the way in, stays on
/// a hold, falls on the way out. The moon follows this.
double lungsAt(List<BreathStep> steps, double elapsed) {
  final (i, p) = breathAt(steps, elapsed);
  // Fullness at the start of each step.
  var level = 0.0;
  final starts = <double>[];
  for (final s in steps) {
    starts.add(level);
    level = switch (s.move) {
      BreathMove.inhale => 0.8,
      BreathMove.topUp => 1.0,
      BreathMove.hold => level,
      BreathMove.exhale => 0.0,
    };
  }
  final from = starts[i];
  final to = i + 1 < steps.length ? starts[i + 1] : starts.first;
  final eased = 0.5 - 0.5 * math.cos(p * math.pi);
  return from + (to - from) * eased;
}
