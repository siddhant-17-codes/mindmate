/// What a person can write in "Write it down": the purposes (each a small
/// template), the sparks that start a page, and how a template's answers
/// become one page of text.
library;

import 'journal.dart';

/// One question in a template, shown as a heading over its own box.
class WritingSection {
  const WritingSection(this.title, this.hint);

  /// Becomes a heading in the saved page.
  final String title;

  /// Shown in the empty box.
  final String hint;
}

/// A reason to write. Open purposes give one blank page; the others ask a
/// few short questions.
class WritingPurpose {
  const WritingPurpose({
    required this.id,
    required this.title,
    required this.blurb,
    required this.icon,
    this.hint = 'Write here…',
    this.sections = const [],
    this.askTo = false,
    this.style = const PageStyle(),
    this.sprint = false,
  });

  final String id;
  final String title;

  /// One line under the title.
  final String blurb;

  /// A name for the app to pick an icon with.
  final String icon;

  /// Shown in the empty page of an open purpose.
  final String hint;

  /// The questions of a structured template (empty: one open page).
  final List<WritingSection> sections;

  /// Asks who the page is to (the unsent letter).
  final bool askTo;

  /// How its pages look to begin with.
  final PageStyle style;

  /// Offered with a no-stop writing timer.
  final bool sprint;

  bool get open => sections.isEmpty;
}

/// The purposes, in the order they are shown.
const writingPurposes = <WritingPurpose>[
  WritingPurpose(
    id: 'free',
    title: 'Free write',
    blurb: 'A blank page. Anything goes.',
    icon: 'pen',
    hint: 'Whatever is here, write it down.',
  ),
  WritingPurpose(
    id: 'dump',
    title: 'Brain dump',
    blurb: 'Empty your head. No order, no grammar.',
    icon: 'bolt',
    hint: 'Everything on your mind, as it comes.',
    sprint: true,
  ),
  WritingPurpose(
    id: 'reframe',
    title: 'Worry to reframe',
    blurb: 'Look at a worry from another side.',
    icon: 'swap',
    sections: [
      WritingSection('The worry', 'What are you worried about?'),
      WritingSection(
        'What my mind says',
        'The thought that keeps coming back.',
      ),
      WritingSection('The facts', 'What is true, for and against it?'),
      WritingSection(
        'Another way to see it',
        'What would you say to a friend who felt this?',
      ),
    ],
  ),
  WritingPurpose(
    id: 'gratitude',
    title: 'Three good things',
    blurb: 'Notice what went right, even small.',
    icon: 'sun',
    sections: [
      WritingSection(
        'Something small that went well',
        'Even a warm cup of tea.',
      ),
      WritingSection('Someone I am glad to have', 'Who, and why?'),
      WritingSection('Something I did well', 'It can be tiny.'),
    ],
  ),
  WritingPurpose(
    id: 'letter',
    title: 'Unsent letter',
    blurb: 'Say it to someone. You will not send it.',
    icon: 'mail',
    hint: 'Say what you never said…',
    askTo: true,
    style: PageStyle(spacing: 2),
  ),
  WritingPurpose(
    id: 'poem',
    title: 'Poem or shayari',
    blurb: 'Let the lines fall where they fall.',
    icon: 'feather',
    hint: 'One line at a time…',
    style: PageStyle(font: 'poem', align: 'center', spacing: 2, size: 2),
  ),
  WritingPurpose(
    id: 'feeling',
    title: 'Name the feeling',
    blurb: 'Put words to it, and it gets lighter.',
    icon: 'heart',
    sections: [
      WritingSection('What I am feeling', 'One or two words are enough.'),
      WritingSection('Where I feel it', 'Chest, stomach, shoulders, jaw…'),
      WritingSection('What it might need', 'Rest, a talk, air, time?'),
    ],
  ),
  WritingPurpose(
    id: 'morning',
    title: 'Morning page',
    blurb: 'Clear your head before the day starts.',
    icon: 'sunrise',
    hint: 'Good morning. What is on your mind?',
    sprint: true,
  ),
  WritingPurpose(
    id: 'proud',
    title: 'Proud of today',
    blurb: 'A win, big or small.',
    icon: 'star',
    hint: 'Something I handled, finished or tried…',
  ),
  WritingPurpose(
    id: 'future',
    title: 'Dear future me',
    blurb: 'A note to read months from now.',
    icon: 'hourglass',
    sections: [
      WritingSection('Right now I feel', 'Be honest, it is just for you.'),
      WritingSection(
        'I hope that by then',
        'What do you want to be different?',
      ),
      WritingSection('Remember this', 'One thing to carry with you.'),
    ],
    style: PageStyle(font: 'hand', size: 2),
  ),
];

/// The purpose with [id], or the free page for an unknown id.
WritingPurpose purposeById(String id) => writingPurposes.firstWhere(
  (p) => p.id == id,
  orElse: () => writingPurposes.first,
);

/// Turns a template's answers into one page of text: each answered question
/// under its heading. Unanswered questions are left out.
String composeWriting(WritingPurpose p, List<String> answers) {
  final out = <String>[];
  for (var i = 0; i < p.sections.length && i < answers.length; i++) {
    final a = answers[i].trim();
    if (a.isNotEmpty) out.add('${p.sections[i].title}\n$a');
  }
  return out.join('\n\n');
}

/// The title an unsent letter gets from who it is to.
String letterTitle(String to) {
  final t = to.trim();
  return t.isEmpty ? 'Unsent letter' : 'Unsent letter to $t';
}

/// Short questions that start a page when there is nothing to say yet.
const writingSparks = <String>[
  'What is one thing you are carrying that you could put down for tonight?',
  'Describe today in three words, then pick one and explain it.',
  'What would you do today if you were not afraid of getting it wrong?',
  'Who made your day a little easier lately? What did they do?',
  'What does your body need right now that you have been ignoring?',
  'Write about a place where you feel completely safe.',
  'What is something you used to believe about yourself that is not true any more?',
  'What are you waiting for permission to do?',
  'Write down a worry. Then write what you would tell a friend who had it.',
  'What did you do this week that you would be proud to tell someone about?',
  'What is the kindest thing you could say to yourself right now?',
  'Describe a small moment from today you would like to keep.',
  'What are three things that are going okay, even in a hard week?',
  'What have you been avoiding, and what is the smallest first step?',
  'Write a few lines about someone you miss.',
  'What would a calm version of you do next?',
  'What made you smile or laugh recently?',
  'What are you looking forward to, even a little?',
  'Which feeling showed up most today? Where did it sit in your body?',
  'What is one rule you follow that you never chose?',
  'Write the thing you wish someone would ask you.',
  'What did you learn about yourself this month?',
  'If today had a colour and a weather, what would they be?',
  'What is something you are good at that you rarely say out loud?',
  'What do you need less of in your life? What more of?',
  'Write about a time you got through something you thought you could not.',
  'What would you tell your younger self about this year?',
  'What is one small thing you can do tomorrow that future you will thank you for?',
  'What are you grateful for that you usually take for granted?',
  'Finish the sentence: "I feel most like myself when…"',
  'What is taking up the most space in your mind right now?',
  'Write a few lines to someone you have forgiven, or want to.',
  'What does rest look like for you, honestly?',
  'What is something you are tired of pretending?',
  'Write about your favourite meal and who you ate it with.',
  'What is one thing you would like to say no to?',
  'Which song matches your mood today, and why?',
  'What would make tomorrow feel lighter?',
  'What do you want to remember about this season of your life?',
  'Write whatever comes, starting with: "Right now…"',
];

/// The spark for [day]: the same all day, a new one tomorrow.
String sparkForDay(DateTime day) {
  final d = DateTime(day.year, day.month, day.day);
  final n = d.difference(DateTime(2026)).inDays.abs();
  return writingSparks[n % writingSparks.length];
}

/// The spark after [current] (a shuffle that never repeats at once).
String nextSpark(String? current, int seed) {
  var i = seed.abs() % writingSparks.length;
  if (writingSparks[i] == current) i = (i + 1) % writingSparks.length;
  return writingSparks[i];
}
