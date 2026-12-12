/// Practices: what they are, how they are grouped, and what has worked for
/// the person. The content is in practice_library.dart; the guided sessions
/// for real moments ("Can't sleep") are in moments.dart.
library;

import 'practice_library.dart';

enum PracticeGoal { calm, sleep, energy, focus }

extension PracticeGoalLabel on PracticeGoal {
  String get label => switch (this) {
    PracticeGoal.calm => 'Calm',
    PracticeGoal.sleep => 'Sleep',
    PracticeGoal.energy => 'Energy',
    PracticeGoal.focus => 'Focus',
  };
}

enum PracticeKind { breathing, yoga, flow, quiet, journal }

/// The sections of the Practices tab, in order.
enum PracticeSection { breathe, move, rest }

extension PracticeSectionText on PracticeSection {
  String get title => switch (this) {
    PracticeSection.breathe => 'Breathe',
    PracticeSection.move => 'Move',
    PracticeSection.rest => 'Rest and reflect',
  };

  String get subtitle => switch (this) {
    PracticeSection.breathe => 'The fastest way to settle your body.',
    PracticeSection.move => 'Short yoga flows and single poses.',
    PracticeSection.rest => 'Sit still, or put it into words.',
  };
}

extension PracticeKindSection on PracticeKind {
  PracticeSection get section => switch (this) {
    PracticeKind.breathing => PracticeSection.breathe,
    PracticeKind.yoga || PracticeKind.flow => PracticeSection.move,
    PracticeKind.quiet || PracticeKind.journal => PracticeSection.rest,
  };
}

/// One pose in a flow, held for [seconds] (in total, both sides together).
class FlowStep {
  const FlowStep(this.pose, this.seconds);
  final String pose;
  final int seconds;
}

class Practice {
  const Practice({
    required this.id,
    required this.name,
    required this.goals,
    required this.minutes,
    required this.kind,
    required this.description,
    this.otherName,
    this.steps = const [],
    this.benefits = const [],
    this.holdSeconds,
    this.bothSides = false,
    this.pattern,
    this.moves = false,
    this.flow = const [],
  });

  /// Saved with each session (`tool` in the database).
  final String id;
  final String name;

  /// The Sanskrit name of a yoga pose, written in English letters.
  final String? otherName;

  /// What it helps with; the first is the main one.
  final List<PracticeGoal> goals;
  final int minutes;
  final PracticeKind kind;
  final String description;
  final List<String> steps;
  final List<String> benefits;

  /// Yoga: how long to hold the pose (each side, when [bothSides]).
  final int? holdSeconds;
  final bool bothSides;

  /// Breathing: the [breathPatterns] id.
  final String? pattern;

  /// Yoga: a movement with the breath (cat-cow), shown as a moving figure,
  /// rather than a pose that is held still.
  final bool moves;

  /// Flow: the poses in order.
  final List<FlowStep> flow;

  PracticeGoal get goal => goals.first;

  /// How long it takes, in seconds.
  int get seconds => switch (kind) {
    PracticeKind.yoga => (holdSeconds ?? 30) * (bothSides ? 2 : 1),
    PracticeKind.flow => flow.fold(0, (a, s) => a + s.seconds),
    _ => minutes * 60,
  };

  /// "45 sec", "3 min", or "1 hour".
  String get durationLabel {
    final s = seconds;
    if (s < 60) return '$s sec';
    if (s >= 3600) return '${s ~/ 3600} hour';
    return '${(s / 60).round()} min';
  }
}

Practice? practiceById(String id) {
  for (final p in practiceLibrary) {
    if (p.id == id) return p;
  }
  return null;
}

/// Practices in [section], in library order.
List<Practice> practicesIn(PracticeSection section) => [
  for (final p in practiceLibrary)
    if (p.kind.section == section) p,
];

/// What has worked for this person: practice or moment ids ranked by how
/// often they felt better afterwards. [effects] maps an id to (times
/// better, average change) and only holds ids with enough rated sessions.
List<(String id, int better, double mean)> whatWorks(
  Map<String, (int, double)> effects,
) {
  final out = [
    for (final e in effects.entries)
      if (e.value.$1 >= 1 && e.value.$2 > 0) (e.key, e.value.$1, e.value.$2),
  ];
  out.sort((a, b) {
    final m = b.$3.compareTo(a.$3);
    return m != 0 ? m : b.$2.compareTo(a.$2);
  });
  return out;
}

/// How the person feels after a practice, compared to before.
enum MoodChange {
  worse(-1, 'Worse'),
  same(0, 'Same'),
  better(1, 'Better');

  const MoodChange(this.value, this.label);

  /// Saved as `change` in the database.
  final int value;
  final String label;
}
