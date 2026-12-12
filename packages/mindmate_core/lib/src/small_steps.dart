/// Today's step: one small, doable thing a day. Planning small, pleasant or
/// useful activities is one of the best-supported ways to lift low mood
/// (behavioural activation). On a heavy day the step is gentler.
library;

import 'circle.dart';

/// The most characters a step may hold. The database rule allows 120.
const stepMax = 120;

const _steps = [
  '10-minute walk after a meal',
  'Step outside for 5 minutes of daylight',
  'Message a friend you have not spoken to in a while',
  'Tidy one small spot: a desk, a shelf or a bag',
  'Stretch for 5 minutes',
  'Cook or eat one proper meal, sitting down',
  'Listen to one song you love, without your phone in hand',
  'Write down one thing that went okay today',
  'Go to bed 20 minutes earlier tonight',
  'Do one small task you have been putting off',
  'Spend 10 minutes on something you used to enjoy',
  'Call someone in your family, just to say hello',
];

const _gentle = [
  'Drink a glass of water by a window',
  'Take a warm shower or wash your face slowly',
  'Two minutes of calm breathing',
  'Sit outside or by a window for 5 minutes',
  'Send one message to someone you trust',
  'Eat something, even something small',
  'Lie down and rest for 10 minutes, without your phone',
];

/// The step for [day] (`YYYY-MM-DD`). [mood] (1–5) chooses gentler steps on
/// a heavy day; [swaps] moves to the next one when the person asks for
/// another. The same inputs always give the same step.
String stepFor(String day, {int? mood, int swaps = 0}) {
  final list = mood != null && mood <= 2 ? _gentle : _steps;
  final i = (dayIndex(day) + swaps) % list.length;
  return list[i];
}
