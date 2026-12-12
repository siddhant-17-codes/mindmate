/// Practices: what they are, how they are grouped, the ready-made plans for
/// "How do you want to feel?", and which one to suggest. The content itself
/// is in practice_library.dart.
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

enum PracticeKind { breathing, yoga, flow, sound, quiet, journal, smallAct }

/// The sections of the Practices tab, in order.
enum PracticeSection { breathe, move, listen, rest, smallActs }

extension PracticeSectionText on PracticeSection {
  String get title => switch (this) {
    PracticeSection.breathe => 'Breathe',
    PracticeSection.move => 'Move',
    PracticeSection.listen => 'Listen',
    PracticeSection.rest => 'Rest and reflect',
    PracticeSection.smallActs => 'Small acts',
  };

  String get subtitle => switch (this) {
    PracticeSection.breathe => 'The fastest way to settle your body.',
    PracticeSection.move => 'Short yoga flows and single poses.',
    PracticeSection.listen => 'Calm sounds, made for MindMate.',
    PracticeSection.rest => 'Sit still, or put it into words.',
    PracticeSection.smallActs => 'Everyday things that lift a day.',
  };
}

extension PracticeKindSection on PracticeKind {
  PracticeSection get section => switch (this) {
    PracticeKind.breathing => PracticeSection.breathe,
    PracticeKind.yoga || PracticeKind.flow => PracticeSection.move,
    PracticeKind.sound => PracticeSection.listen,
    PracticeKind.quiet || PracticeKind.journal => PracticeSection.rest,
    PracticeKind.smallAct => PracticeSection.smallActs,
  };

  /// Guided in the app with a timer or sound (gets a play button).
  bool get guided => this != PracticeKind.smallAct;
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
    this.sound,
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

  /// Sound: the file name in assets/sounds, without `.ogg`.
  final String? sound;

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

/// A short, ordered plan for "How do you want to feel?".
class FeelPlan {
  const FeelPlan({
    required this.goal,
    required this.label,
    required this.title,
    required this.intro,
    required this.practices,
  });

  final PracticeGoal goal;

  /// On the button: "Calm down".
  final String label;

  /// On the plan screen: "Calm down in 10 minutes".
  final String title;
  final String intro;
  final List<String> practices;

  List<Practice> get items => [
    for (final id in practices)
      if (practiceById(id) case final p?) p,
  ];

  /// How long the plan takes. A sound plays on in the background (as you
  /// fall asleep or work), so it does not count.
  int get seconds => items
      .where((p) => p.kind != PracticeKind.sound)
      .fold(0, (a, p) => a + p.seconds);
}

const feelPlans = <FeelPlan>[
  FeelPlan(
    goal: PracticeGoal.calm,
    label: 'Calm down',
    title: 'Calm down',
    intro:
        'Slow your breath first, then let your body rest, then sit with a '
        'calm sound.',
    practices: ['calm_sigh', 'child_pose', 'quiet'],
  ),
  FeelPlan(
    goal: PracticeGoal.sleep,
    label: 'Sleep',
    title: 'Wind down for sleep',
    intro:
        'Breathe slowly, stretch gently, then let rain play as you drift '
        'off. Dim the screen and lie down for the last one.',
    practices: ['slow_breathing', 'wind_down', 'sound_rain'],
  ),
  FeelPlan(
    goal: PracticeGoal.energy,
    label: 'More energy',
    title: 'Lift your energy',
    intro:
        'Wake the body with a short flow, drink some water, then get some '
        'daylight on a walk.',
    practices: ['morning_flow', 'hydrate', 'walk'],
  ),
  FeelPlan(
    goal: PracticeGoal.focus,
    label: 'Focus',
    title: 'Clear your head',
    intro:
        'Count your breaths to quiet the noise, loosen up at your desk, '
        'then work with brown noise in the background.',
    practices: ['box_breathing', 'desk_reset', 'sound_brown'],
  ),
];

FeelPlan feelPlan(PracticeGoal g) => feelPlans.firstWhere((p) => p.goal == g);

/// The practice to suggest first, and why.
class Suggestion {
  const Suggestion(this.practice, this.reason);
  final Practice practice;
  final String reason;
}

/// Picks one guided practice to feature: the one that has helped most (from
/// [effects], practice id to sessions and average change), else one that
/// fits how the person has been (short sleep, a heavy day), else one that
/// fits the time of day ([hour], 0–23).
Suggestion suggestPractice({
  Map<String, (int, double)> effects = const {},
  double? lastSleepHours,
  int? todayMood,
  int? hour,
}) {
  final helped = [
    for (final e in effects.entries)
      if (e.value.$1 >= 3 && e.value.$2 > 0) e,
  ];
  helped.sort((a, b) => b.value.$2.compareTo(a.value.$2));
  for (final e in helped) {
    final p = practiceById(e.key);
    if (p != null && p.kind.guided) {
      return Suggestion(p, 'Helped you ${e.value.$1} times');
    }
  }
  if (todayMood != null && todayMood <= 2) {
    return Suggestion(practiceById('calm_sigh')!, 'For a heavy day');
  }
  if (hour != null && (hour >= 21 || hour < 4)) {
    return Suggestion(practiceById('wind_down')!, 'Before bed');
  }
  if (lastSleepHours != null && lastSleepHours < 6) {
    return Suggestion(practiceById('slow_breathing')!, 'After a short night');
  }
  if (hour != null && hour >= 5 && hour < 11) {
    return Suggestion(practiceById('morning_flow')!, 'To start the day');
  }
  return Suggestion(practiceById('calm_sigh')!, 'Three minutes to settle');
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
