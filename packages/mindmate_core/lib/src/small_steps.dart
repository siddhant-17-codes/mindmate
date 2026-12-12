/// Today's step: one small, doable thing a day. Planning small, pleasant or
/// useful activities is one of the best-supported ways to lift low mood
/// (behavioural activation). On a heavy day the step is gentler. The person
/// can also choose a step from the list or write their own.
library;

import 'circle.dart';

/// The most characters a step may hold. The database rule allows 120.
const stepMax = 120;

enum StepKind { move, outside, connect, tidy, care, enjoy }

extension StepKindLabel on StepKind {
  String get label => switch (this) {
    StepKind.move => 'Move',
    StepKind.outside => 'Get outside',
    StepKind.connect => 'Connect',
    StepKind.tidy => 'Tidy and do',
    StepKind.care => 'Look after yourself',
    StepKind.enjoy => 'Enjoy something',
  };
}

/// Every step, grouped by kind.
const stepLibrary = <StepKind, List<String>>{
  StepKind.move: [
    '10-minute walk after a meal',
    'Stretch for 5 minutes',
    'Take the stairs instead of the lift today',
    'Dance to one song, alone in your room',
    'Do the Morning flow in Practices',
    'Stand up and walk around every hour while you work',
    'Do 10 slow squats or wall push-ups',
  ],
  StepKind.outside: [
    'Step outside for 5 minutes of daylight',
    'Sit on a balcony or terrace for 10 minutes, without your phone',
    'Walk to a shop instead of ordering',
    'Watch the sky for 5 minutes this evening',
    'Find one green spot nearby and spend a few minutes there',
    'Water a plant, or buy one',
  ],
  StepKind.connect: [
    'Message a friend you have not spoken to in a while',
    'Call someone in your family, just to say hello',
    'Eat one meal with someone today',
    'Tell someone one thing you like about them',
    'Reply to a message you have been putting off',
    'Ask someone how their day really was, and listen',
    'Send a voice note instead of a text',
  ],
  StepKind.tidy: [
    'Tidy one small spot: a desk, a shelf or a bag',
    'Do one small task you have been putting off',
    'Make your bed',
    'Clear 20 old photos or screenshots from your phone',
    'Write tomorrow\'s three most important things',
    'Wash the dishes before you sleep',
    'Spend 15 minutes on one thing you are learning',
  ],
  StepKind.care: [
    'Cook or eat one proper meal, sitting down',
    'Go to bed 20 minutes earlier tonight',
    'Drink a glass of water with each meal',
    'Put your phone away 30 minutes before bed',
    'Take a warm shower and put on clean clothes',
    'Write down one thing that went okay today',
    'Try the Calm sigh in Practices for 3 minutes',
  ],
  StepKind.enjoy: [
    'Listen to one song you love, without your phone in hand',
    'Spend 10 minutes on something you used to enjoy',
    'Read 10 pages of a book',
    'Make yourself a cup of chai or coffee and drink it slowly',
    'Draw, doodle or colour for 10 minutes',
    'Watch something that makes you laugh',
    'Cook something new, even something simple',
  ],
};

/// For a heavy day: smaller and kinder.
const gentleSteps = [
  'Drink a glass of water by a window',
  'Take a warm shower or wash your face slowly',
  'Two minutes of calm breathing',
  'Sit outside or by a window for 5 minutes',
  'Send one message to someone you trust',
  'Eat something, even something small',
  'Lie down and rest for 10 minutes, without your phone',
  'Open a window and take five slow breaths',
  'Put on a song that comforts you',
];

/// All steps in one list, mixed so that kinds take turns.
final List<String> _allSteps = () {
  final lists = stepLibrary.values.toList();
  final longest = lists.fold(0, (a, l) => l.length > a ? l.length : a);
  return [
    for (var i = 0; i < longest; i++)
      for (final l in lists)
        if (i < l.length) l[i],
  ];
}();

/// How many steps there are (not counting the gentle ones).
int get stepCount => _allSteps.length;

/// The step for [day] (`YYYY-MM-DD`). [mood] (1–5) chooses gentler steps on
/// a heavy day; [swaps] moves to the next one when the person asks for
/// another. The same inputs always give the same step.
String stepFor(String day, {int? mood, int swaps = 0}) {
  final list = mood != null && mood <= 2 ? gentleSteps : _allSteps;
  final i = (dayIndex(day) * 5 + swaps) % list.length;
  return list[i];
}
