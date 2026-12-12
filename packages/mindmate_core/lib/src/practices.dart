/// The practice library: yoga poses, guided breathing, a quiet timer,
/// journaling and small self-care practices. The yoga steps and benefits
/// are the ones checked for the original app, kept word for word.
library;

enum PracticeGoal { calm, sleep, energy, focus }

extension PracticeGoalLabel on PracticeGoal {
  String get label => switch (this) {
    PracticeGoal.calm => 'Calm',
    PracticeGoal.sleep => 'Sleep',
    PracticeGoal.energy => 'Energy',
    PracticeGoal.focus => 'Focus',
  };
}

enum PracticeKind { yoga, breathing, quiet, journal, selfCare }

class Practice {
  const Practice({
    required this.id,
    required this.name,
    required this.goal,
    required this.minutes,
    required this.kind,
    required this.description,
    this.otherName,
    this.steps = const [],
    this.benefits = const [],
    this.image,
  });

  /// Saved with each session (`tool` in the database).
  final String id;
  final String name;

  /// The Sanskrit name of a yoga pose, written in English letters.
  final String? otherName;
  final PracticeGoal goal;
  final int minutes;
  final PracticeKind kind;
  final String description;
  final List<String> steps;
  final List<String> benefits;
  final String? image;
}

/// Shown on every yoga pose.
const yogaCaution =
    'Go gently and stop if anything hurts. If you are pregnant, injured or '
    'have a health condition, check with a doctor before trying new poses.';

const practiceLibrary = <Practice>[
  Practice(
    id: 'breathing',
    name: 'Calm breathing',
    goal: PracticeGoal.calm,
    minutes: 2,
    kind: PracticeKind.breathing,
    description:
        'Breathe in for 4 seconds, hold for 4, breathe out for 4. The moon '
        'guides you.',
    steps: [
      'Sit comfortably and close your eyes.',
      'Inhale slowly for 4 seconds.',
      'Hold your breath for 4 seconds.',
      'Exhale slowly for 4 seconds.',
      'Repeat for 5–10 rounds.',
    ],
    benefits: [
      'Reduces anxiety and stress.',
      'Improves focus and clarity.',
      'Promotes relaxation and calm.',
    ],
  ),
  Practice(
    id: 'quiet',
    name: 'Quiet minutes',
    goal: PracticeGoal.calm,
    minutes: 3,
    kind: PracticeKind.quiet,
    description:
        'A few minutes to sit still. Watch the moon and let your thoughts '
        'drift past.',
  ),
  Practice(
    id: 'journal',
    name: 'Write it down',
    goal: PracticeGoal.calm,
    minutes: 5,
    kind: PracticeKind.journal,
    description: 'Put what is on your mind into words. Only you can see it.',
  ),
  Practice(
    id: 'child_pose',
    name: "Child's pose",
    otherName: 'Balasana',
    goal: PracticeGoal.calm,
    minutes: 3,
    kind: PracticeKind.yoga,
    image: 'assets/elements/child_pose.jpg',
    description: 'A restful pose that stretches the lower back.',
    steps: [
      'Kneel on the mat and bring your big toes together.',
      'Separate your knees about hip-width apart.',
      'Sit back on your heels.',
      'Stretch your arms forward and rest your forehead on the mat.',
      'Breathe deeply and relax your body.',
    ],
    benefits: [
      'Gently stretches hips, thighs, and ankles',
      'Relieves stress and fatigue',
      'Calms the mind and body',
      'Improves flexibility of the spine',
    ],
  ),
  Practice(
    id: 'mountain_pose',
    name: 'Mountain pose',
    otherName: 'Tadasana',
    goal: PracticeGoal.focus,
    minutes: 2,
    kind: PracticeKind.yoga,
    image: 'assets/elements/mountain_pose.jpg',
    description: 'A basic standing pose for grounding and balance.',
    steps: [
      'Stand tall with feet together.',
      'Arms at sides with palms facing forward.',
      'Distribute your weight evenly.',
      'Hold and breathe deeply for a few moments.',
    ],
    benefits: [
      'Improves posture',
      'Increases awareness',
      'Promotes balance and calmness',
    ],
  ),
  Practice(
    id: 'pigeon_pose',
    name: 'Pigeon pose',
    otherName: 'Eka Pada Rajakapotasana',
    goal: PracticeGoal.calm,
    minutes: 5,
    kind: PracticeKind.yoga,
    image: 'assets/elements/pigeon_pose.png',
    description: 'A common pose that stretches the whole body.',
    steps: [
      'Begin in a tabletop position.',
      'Bring your right knee forward toward your right wrist.',
      'Extend your left leg straight back behind you.',
      'Lower your torso down over your right leg.',
      'Rest on your forearms or stretch your arms forward.',
      'Breathe deeply and hold.',
    ],
    benefits: [
      'Opens the hips and stretches hip flexors',
      'Relieves tension and stress',
      'Improves posture and alignment',
      'Helps alleviate lower back pain',
    ],
  ),
  Practice(
    id: 'warrior_pose',
    name: 'Warrior I',
    otherName: 'Virabhadrasana I',
    goal: PracticeGoal.energy,
    minutes: 3,
    kind: PracticeKind.yoga,
    image: 'assets/elements/warrior_pose.jpg',
    description: 'A strength-building pose that boosts confidence.',
    steps: [
      'Start in a standing position, step one foot back.',
      'Bend your front knee at a 90-degree angle.',
      'Raise both arms overhead, palms facing each other.',
      'Square your hips and chest forward.',
      'Hold the pose while breathing deeply.',
    ],
    benefits: [
      'Strengthens legs, arms, and back',
      'Increases stamina and focus',
      'Opens chest and lungs',
      'Improves balance and stability',
    ],
  ),
  Practice(
    id: 'eagle_pose',
    name: 'Eagle pose',
    otherName: 'Garudasana',
    goal: PracticeGoal.focus,
    minutes: 3,
    kind: PracticeKind.yoga,
    image: 'assets/elements/eagle_pose.png',
    description:
        'A standing balance pose that stretches the shoulders, hips, and '
        'thighs while improving focus and coordination.',
    steps: [
      'Stand tall and slightly bend your knees.',
      'Wrap your right thigh over your left thigh.',
      'Cross your right arm under the left and press palms together.',
      'Lift elbows and keep fingers pointing upward.',
      'Hold the pose and maintain your balance.',
    ],
    benefits: [
      'Improves balance and concentration',
      'Stretches shoulders, thighs, and hips',
      'Strengthens legs and ankles',
      'Releases tension in upper back',
    ],
  ),
  Practice(
    id: 'plank_pose',
    name: 'Plank pose',
    otherName: 'Phalakasana',
    goal: PracticeGoal.energy,
    minutes: 2,
    kind: PracticeKind.yoga,
    image: 'assets/elements/plank_pose.png',
    description:
        'A core-strengthening pose that builds endurance and stability '
        'through the arms, shoulders, and abdomen.',
    steps: [
      'Start on hands and knees.',
      'Step feet back to align shoulders, hips, and ankles.',
      'Engage core and keep your back flat.',
      'Hold your gaze down to keep neck neutral.',
      'Maintain a straight line from head to heels.',
    ],
    benefits: [
      'Strengthens core, shoulders, arms, and legs',
      'Improves posture and balance',
      'Enhances endurance and stability',
      'Supports overall body alignment',
    ],
  ),
  Practice(
    id: 'walk',
    name: 'Take a walk',
    goal: PracticeGoal.energy,
    minutes: 15,
    kind: PracticeKind.selfCare,
    description: 'Step outside and walk for 10–15 minutes in nature.',
    steps: [
      'Put on comfortable shoes.',
      'Choose a peaceful route (like a park).',
      'Walk mindfully, focusing on your breath.',
      'Observe nature around you.',
    ],
    benefits: [
      'Boosts mood and energy.',
      'Improves cardiovascular health.',
      'Reduces stress levels.',
    ],
  ),
  Practice(
    id: 'stretch',
    name: 'Stretch',
    goal: PracticeGoal.energy,
    minutes: 5,
    kind: PracticeKind.selfCare,
    description: 'Do a few light stretches to relax your muscles.',
    steps: [
      'Stand or sit upright.',
      'Stretch arms overhead and take a deep breath.',
      'Gently rotate neck and shoulders.',
      'Touch your toes if comfortable.',
    ],
    benefits: [
      'Relieves muscle tension.',
      'Improves posture.',
      'Enhances flexibility.',
    ],
  ),
  Practice(
    id: 'gratitude',
    name: 'Gratitude note',
    goal: PracticeGoal.calm,
    minutes: 5,
    kind: PracticeKind.selfCare,
    description: "Write one thing you're grateful for today.",
    steps: [
      'Find a quiet spot with your journal or notes app.',
      'Reflect on something positive from today.',
      'Write it down and feel the emotion fully.',
    ],
    benefits: [
      'Increases positivity.',
      'Improves self-esteem.',
      'Reduces negative emotions.',
    ],
  ),
  Practice(
    id: 'music',
    name: 'Listen to music',
    goal: PracticeGoal.calm,
    minutes: 10,
    kind: PracticeKind.selfCare,
    description: 'Play your favorite calming or uplifting music.',
    steps: [
      'Choose a playlist or album you enjoy.',
      'Find a quiet space to sit or lie down.',
      'Close your eyes and listen mindfully.',
      'Focus on how the music makes you feel.',
    ],
    benefits: [
      'Elevates mood.',
      'Reduces stress hormones.',
      'Boosts creativity and emotional release.',
    ],
  ),
  Practice(
    id: 'unplug',
    name: 'Unplug from screens',
    goal: PracticeGoal.sleep,
    minutes: 30,
    kind: PracticeKind.selfCare,
    description: 'Take a 30-minute break from all screens.',
    steps: [
      'Put your phone on airplane mode or silent.',
      'Engage in a screen-free activity (e.g., read a book).',
      'Avoid checking notifications.',
      'Take deep breaths or meditate if needed.',
    ],
    benefits: [
      'Reduces eye strain.',
      'Improves sleep quality.',
      'Increases focus and presence.',
    ],
  ),
  Practice(
    id: 'read',
    name: 'Read a book',
    goal: PracticeGoal.focus,
    minutes: 15,
    kind: PracticeKind.selfCare,
    description: 'Read a few pages of a book you love or want to explore.',
    steps: [
      'Choose a book that interests you.',
      'Turn off notifications and distractions.',
      'Read for at least 10–20 minutes.',
      'Reflect on what you’ve read afterward.',
    ],
    benefits: [
      'Improves concentration.',
      'Inspires imagination.',
      'Provides mental escape and learning.',
    ],
  ),
  Practice(
    id: 'nap',
    name: 'Take a power nap',
    goal: PracticeGoal.energy,
    minutes: 20,
    kind: PracticeKind.selfCare,
    description: 'Recharge with a short, refreshing nap.',
    steps: [
      'Set an alarm for 15–20 minutes.',
      'Lie in a quiet, comfortable space.',
      'Close your eyes and relax your muscles.',
      'Let your mind drift into rest.',
    ],
    benefits: [
      'Restores energy.',
      'Enhances alertness and memory.',
      'Reduces fatigue and improves mood.',
    ],
  ),
  Practice(
    id: 'declutter',
    name: 'Declutter a space',
    goal: PracticeGoal.focus,
    minutes: 15,
    kind: PracticeKind.selfCare,
    description: 'Organize or clean a small space like your desk or drawer.',
    steps: [
      'Pick a small area (desk, shelf, drawer).',
      'Remove items and wipe the surface.',
      'Sort what you need and don’t need.',
      'Put things back neatly and donate or discard the rest.',
    ],
    benefits: [
      'Creates a sense of control and clarity.',
      'Reduces visual stress.',
      'Boosts productivity and calm.',
    ],
  ),
  Practice(
    id: 'detox',
    name: 'Digital detox',
    goal: PracticeGoal.sleep,
    minutes: 60,
    kind: PracticeKind.selfCare,
    description: 'Take a complete break from digital devices for 1 hour.',
    steps: [
      'Turn off notifications or switch to airplane mode.',
      'Put away your phone, laptop, and tablet.',
      'Engage in a screen-free activity (like journaling, walking, or '
          'drawing).',
      'Reflect on how you feel after the break.',
    ],
    benefits: [
      'Reduces eye and brain fatigue.',
      'Improves mindfulness and presence.',
      'Supports better sleep and focus.',
    ],
  ),
  Practice(
    id: 'hydrate',
    name: 'Hydrate',
    goal: PracticeGoal.energy,
    minutes: 2,
    kind: PracticeKind.selfCare,
    description: 'Drink a glass of water and stay refreshed.',
    steps: [
      'Fill a clean glass or bottle with water.',
      'Sit down and drink slowly.',
      'Take deep breaths in between sips.',
    ],
    benefits: [
      'Improves brain function.',
      'Aids digestion.',
      'Prevents fatigue and headaches.',
    ],
  ),
];

Practice? practiceById(String id) {
  for (final p in practiceLibrary) {
    if (p.id == id) return p;
  }
  return null;
}

/// The practice to suggest first, and why.
class Suggestion {
  const Suggestion(this.practice, this.reason);
  final Practice practice;
  final String reason;
}

/// Picks one practice to feature: the one that has helped most (from
/// [effects], tool id to sessions and average change), else one that fits
/// how the person has been (short sleep, a heavy day), else calm breathing.
Suggestion suggestPractice({
  Map<String, (int, double)> effects = const {},
  double? lastSleepHours,
  int? todayMood,
}) {
  final helped = [
    for (final e in effects.entries)
      if (e.value.$1 >= 3 && e.value.$2 > 0) e,
  ];
  helped.sort((a, b) => b.value.$2.compareTo(a.value.$2));
  for (final e in helped) {
    final p = practiceById(e.key);
    if (p != null) {
      return Suggestion(p, 'Lifted your mood ${e.value.$1} times');
    }
  }
  if (lastSleepHours != null && lastSleepHours < 6) {
    return Suggestion(practiceById('unplug')!, 'After a short night');
  }
  if (todayMood != null && todayMood <= 2) {
    return Suggestion(practiceById('breathing')!, 'For a heavy day');
  }
  return Suggestion(practiceById('breathing')!, 'Two minutes to settle');
}
