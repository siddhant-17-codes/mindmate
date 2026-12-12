/// Moments: guided sessions for what is happening right now ("Can't sleep",
/// "Panic rising"). Each is one continuous session of a few steps (breath,
/// movement, grounding, writing, rest), picked for that moment from what
/// research shows helps, with music or a calm sound underneath. The person
/// sets nothing up: they tap the moment and it begins.
library;

enum MomentStepKind { breathe, move, ground, write, rest }

class MomentStep {
  const MomentStep(
    this.kind,
    this.seconds, {
    required this.title,
    this.lines = const [],
    this.pattern,
    this.pose,
  });

  final MomentStepKind kind;
  final int seconds;

  /// Shown large: "Breathe slowly", "Name five things you can see".
  final String title;

  /// Prompts shown one after another through the step, or how-to lines.
  final List<String> lines;

  /// Breathe: the breathPatterns id.
  final String? pattern;

  /// Move: the practice id of the pose.
  final String? pose;
}

class Moment {
  const Moment({
    required this.id,
    required this.title,
    required this.intro,
    required this.why,
    required this.steps,
    this.source,
    this.track,
    this.layer,
    this.urgent = false,
  });

  /// Saved with each session as `moment_<id>`.
  final String id;

  /// On the tile: "Can't sleep".
  final String title;

  /// Before it starts: what is about to happen, in one line.
  final String intro;

  /// Why these steps help, in plain words.
  final String why;

  /// Where that comes from (a study), if from one.
  final String? source;

  final List<MomentStep> steps;

  /// The music track that plays underneath (music.dart id), if any.
  final String? track;

  /// A nature sound that plays underneath (assets/sounds name), if any.
  final String? layer;

  /// Shows the way to urgent help at the end ("Panic rising").
  final bool urgent;

  String get sessionId => 'moment_$id';

  int get seconds => steps.fold(0, (a, s) => a + s.seconds);

  /// "4 min".
  String get durationLabel => '${(seconds / 60).round()} min';
}

const _bodyScan = [
  'Let your feet go heavy.',
  'Let your legs sink into the bed.',
  'Soften your belly. Let it rise and fall.',
  'Drop your shoulders away from your ears.',
  'Unclench your jaw. Let your tongue rest.',
  'Smooth the space between your eyebrows.',
  'Your whole body is heavy and warm.',
];

const _ground = [
  'Name 5 things you can see.',
  'Name 4 things you can feel: your feet, the chair, your clothes.',
  'Name 3 things you can hear.',
  'Name 2 things you can smell, or like the smell of.',
  'Name 1 thing you can taste, or take a sip of water.',
];

const moments = <Moment>[
  Moment(
    id: 'cant_sleep',
    title: "Can't sleep",
    intro: 'Lie down and dim your screen. Slow breathing, then let go.',
    why:
        'Breathing out longer than in slows the heart and calms the body. A '
        'body scan gives a busy mind somewhere gentle to rest instead of '
        'replaying the day.',
    source: 'Zaccaro et al., Frontiers in Human Neuroscience, 2018',
    track: 'starlight_lullaby',
    layer: 'rain',
    steps: [
      MomentStep(
        MomentStepKind.breathe,
        120,
        title: 'Breathe slowly',
        pattern: 'slow_breathing',
      ),
      MomentStep(
        MomentStepKind.rest,
        150,
        title: 'Let your body go heavy',
        lines: _bodyScan,
      ),
      MomentStep(
        MomentStepKind.rest,
        60,
        title: 'Stay here',
        lines: [
          'Nothing to do now.',
          'If a thought comes, let it pass like a cloud.',
          'The music will fade on its own.',
        ],
      ),
    ],
  ),
  Moment(
    id: 'mind_racing',
    title: 'Mind racing',
    intro: 'Empty your head onto the page first, then slow your breath.',
    why:
        'Writing worries down takes them out of your working memory, so '
        'they stop going round and round. Slow breathing then settles what '
        'is left.',
    source: 'Ramirez and Beilock, Science, 2011',
    track: 'rainy_window',
    steps: [
      MomentStep(
        MomentStepKind.write,
        120,
        title: 'Empty your head',
        lines: [
          'Write every thought down, in any order. It does not need to make '
              'sense. Only you will see it.',
        ],
      ),
      MomentStep(
        MomentStepKind.breathe,
        120,
        title: 'Now slow your breath',
        pattern: 'slow_breathing',
      ),
    ],
  ),
  Moment(
    id: 'pressure',
    title: 'Exam or work pressure',
    intro: 'Calm your body, name the worry, then loosen up.',
    why:
        'A long sigh is one of the fastest ways to bring stress down. '
        'Writing about a worry just before a test has been shown to improve '
        'scores in anxious students, because the worry stops taking up room.',
    source: 'Balban et al., 2023; Ramirez and Beilock, 2011',
    track: 'open_sky',
    steps: [
      MomentStep(
        MomentStepKind.breathe,
        90,
        title: 'Two breaths in, one long out',
        pattern: 'calm_sigh',
      ),
      MomentStep(
        MomentStepKind.write,
        90,
        title: 'Name the worry',
        lines: [
          'What are you worried will happen? Write it plainly. Then write '
              'one small thing you can do about it.',
        ],
      ),
      MomentStep(
        MomentStepKind.move,
        60,
        title: 'Loosen your neck',
        pose: 'neck_release',
      ),
      MomentStep(
        MomentStepKind.move,
        40,
        title: 'Open your chest',
        pose: 'chest_opener',
      ),
    ],
  ),
  Moment(
    id: 'feeling_low',
    title: 'Feeling low',
    intro: 'Move a little, find one good thing, pick one tiny step.',
    why:
        'When mood is low, waiting to feel like doing something rarely '
        'works. Small actions come first and the lift follows. This idea, '
        'behavioural activation, is one of the best-studied ways to help '
        'low mood.',
    source: 'Cuijpers et al., Clinical Psychology Review, 2007',
    track: 'morning_light',
    steps: [
      MomentStep(
        MomentStepKind.move,
        40,
        title: 'Reach up and over',
        pose: 'side_bend',
      ),
      MomentStep(
        MomentStepKind.move,
        30,
        title: 'Stand tall',
        pose: 'mountain_pose',
      ),
      MomentStep(
        MomentStepKind.write,
        90,
        title: 'One thing that went okay',
        lines: [
          'However small: a cup of tea, a message, a moment of sun. Write '
              'it down.',
        ],
      ),
      MomentStep(
        MomentStepKind.rest,
        30,
        title: 'Now one tiny step',
        lines: [
          'Pick something that takes two minutes: open a window, drink a '
              'glass of water, step outside, text someone.',
          'Do it right after this. That is enough for now.',
        ],
      ),
    ],
  ),
  Moment(
    id: 'angry',
    title: 'Angry',
    intro: 'Let the heat out with your breath, then put it into words.',
    why:
        'Long out-breaths calm the body. Putting a feeling into words, even '
        'just naming it, has been shown to quiet the brain\'s alarm centre.',
    source: 'Lieberman et al., Psychological Science, 2007',
    track: 'night_lofi',
    steps: [
      MomentStep(
        MomentStepKind.breathe,
        90,
        title: 'Two breaths in, one long out',
        pattern: 'calm_sigh',
      ),
      MomentStep(
        MomentStepKind.write,
        90,
        title: 'Name it',
        lines: [
          'What happened? What are you feeling: angry, hurt, ignored? What '
              'did you need?',
        ],
      ),
      MomentStep(
        MomentStepKind.breathe,
        60,
        title: 'Settle',
        pattern: 'slow_breathing',
      ),
    ],
  ),
  Moment(
    id: 'panic',
    title: 'Panic rising',
    intro: 'You are safe to stop here. Breathe out long, then use your senses.',
    why:
        'A panic surge usually peaks within minutes and then eases. A long '
        'out-breath tells your body it is safe; naming what you see and hear '
        'brings your mind back to the room.',
    source: 'Balban et al., Cell Reports Medicine, 2023',
    layer: 'ocean',
    urgent: true,
    steps: [
      MomentStep(
        MomentStepKind.breathe,
        60,
        title: 'Breathe out long',
        pattern: 'calm_sigh',
      ),
      MomentStep(
        MomentStepKind.ground,
        100,
        title: 'Come back to the room',
        lines: _ground,
      ),
      MomentStep(
        MomentStepKind.breathe,
        90,
        title: 'Slow and steady',
        pattern: 'slow_breathing',
      ),
    ],
  ),
  Moment(
    id: 'body_tense',
    title: 'Body tense',
    intro: 'Four gentle stretches from neck to back, then rest.',
    why:
        'Stress tightens the neck, shoulders and back. Slow stretches '
        'timed with the breath release that tension and send the body a '
        'signal to calm down.',
    track: 'evening_raga',
    steps: [
      MomentStep(
        MomentStepKind.move,
        60,
        title: 'Release your neck',
        pose: 'neck_release',
      ),
      MomentStep(
        MomentStepKind.move,
        40,
        title: 'Open your chest',
        pose: 'chest_opener',
      ),
      MomentStep(
        MomentStepKind.move,
        60,
        title: 'Roll your spine',
        pose: 'cat_cow',
      ),
      MomentStep(
        MomentStepKind.move,
        60,
        title: 'Rest in child\'s pose',
        pose: 'child_pose',
      ),
      MomentStep(
        MomentStepKind.breathe,
        60,
        title: 'Breathe slowly',
        pattern: 'slow_breathing',
      ),
    ],
  ),
  Moment(
    id: 'cant_focus',
    title: "Can't focus",
    intro: 'Clear the noise, stretch, pick one thing. Music keeps playing.',
    why:
        'Counting a steady breath gives a scattered mind one simple job. '
        'Then choosing a single next task makes it easier to start; the '
        'music stays on while you work.',
    track: 'deep_focus',
    steps: [
      MomentStep(
        MomentStepKind.breathe,
        90,
        title: 'Count your breath',
        pattern: 'box_breathing',
      ),
      MomentStep(
        MomentStepKind.move,
        40,
        title: 'Reach up and over',
        pose: 'side_bend',
      ),
      MomentStep(
        MomentStepKind.write,
        45,
        title: 'Pick one thing',
        lines: ['What is the one thing you will do next? Just one.'],
      ),
    ],
  ),
];

Moment? momentById(String id) {
  for (final m in moments) {
    if (m.id == id || m.sessionId == id) return m;
  }
  return null;
}

/// The moment to show first: at night "Can't sleep", on a heavy day
/// "Feeling low", in working hours "Can't focus". Null when nothing stands
/// out.
Moment? momentForNow({int? hour, int? todayMood}) {
  if (hour != null && (hour >= 22 || hour < 4)) return momentById('cant_sleep');
  if (todayMood != null && todayMood <= 2) return momentById('feeling_low');
  if (hour != null && hour >= 9 && hour < 18) return momentById('cant_focus');
  return null;
}
