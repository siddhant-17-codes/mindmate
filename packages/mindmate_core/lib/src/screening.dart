/// PHQ-9 (depression) and GAD-7 (anxiety) screening questionnaires.
///
/// Both are free to use and reproduce. Scoring and severity bands follow the
/// published instruments. Results are screening information, not a diagnosis.
library;

enum Instrument { phq9, gad7 }

enum Severity { minimal, mild, moderate, moderatelySevere, severe }

/// The four answer options shared by both questionnaires.
const answerOptions = <String>[
  'Not at all',
  'Several days',
  'More than half the days',
  'Nearly every day',
];

const _phq9Items = <String>[
  'Little interest or pleasure in doing things',
  'Feeling down, depressed, or hopeless',
  'Trouble falling or staying asleep, or sleeping too much',
  'Feeling tired or having little energy',
  'Poor appetite or overeating',
  'Feeling bad about yourself, or that you are a failure or have let yourself or your family down',
  'Trouble concentrating on things, such as reading or watching television',
  'Moving or speaking so slowly that other people could have noticed, or the opposite: being so fidgety or restless that you have been moving around a lot more than usual',
  'Thoughts that you would be better off dead, or of hurting yourself in some way',
];

const _gad7Items = <String>[
  'Feeling nervous, anxious, or on edge',
  'Not being able to stop or control worrying',
  'Worrying too much about different things',
  'Trouble relaxing',
  'Being so restless that it is hard to sit still',
  'Becoming easily annoyed or irritable',
  'Feeling afraid, as if something awful might happen',
];

extension InstrumentInfo on Instrument {
  /// Firestore value, matching firestore.rules.
  String get id => this == Instrument.phq9 ? 'PHQ9' : 'GAD7';

  String get title => this == Instrument.phq9 ? 'PHQ-9' : 'GAD-7';

  String get stem =>
      'Over the last 2 weeks, how often have you been bothered by the following?';

  List<String> get items => this == Instrument.phq9 ? _phq9Items : _gad7Items;

  int get maxScore => items.length * 3;

  Severity severityFor(int score) {
    if (score < 5) return Severity.minimal;
    if (score < 10) return Severity.mild;
    if (score < 15) return Severity.moderate;
    if (this == Instrument.gad7) return Severity.severe; // GAD-7: 15-21
    return score < 20 ? Severity.moderatelySevere : Severity.severe;
  }

  static Instrument fromId(String id) => switch (id) {
        'PHQ9' => Instrument.phq9,
        'GAD7' => Instrument.gad7,
        _ => throw ArgumentError.value(id, 'id', 'unknown instrument'),
      };
}

extension SeverityLabel on Severity {
  String get label => switch (this) {
        Severity.minimal => 'minimal',
        Severity.mild => 'mild',
        Severity.moderate => 'moderate',
        Severity.moderatelySevere => 'moderately severe',
        Severity.severe => 'severe',
      };
}

class ScreeningResult {
  ScreeningResult(this.instrument, List<int> answers)
      : answers = List.unmodifiable(answers) {
    if (answers.length != instrument.items.length) {
      throw ArgumentError(
          '${instrument.title} needs ${instrument.items.length} answers, got ${answers.length}');
    }
    for (final a in answers) {
      if (a < 0 || a > 3) {
        throw ArgumentError.value(a, 'answers', 'each answer must be 0-3');
      }
    }
  }

  final Instrument instrument;
  final List<int> answers;

  int get score => answers.fold(0, (a, b) => a + b);

  Severity get severity => instrument.severityFor(score);

  /// PHQ-9 item 9 asks about thoughts of death or self-harm. Any answer other
  /// than "Not at all" must open the safety path, whatever the total score.
  bool get needsSafetyCheck =>
      instrument == Instrument.phq9 && answers[8] > 0;

  /// A change of 5 or more points is the usual threshold for a clinically
  /// meaningful change on both instruments.
  bool meaningfullyWorseThan(ScreeningResult previous) =>
      previous.instrument == instrument && score - previous.score >= 5;

  bool meaningfullyBetterThan(ScreeningResult previous) =>
      previous.instrument == instrument && previous.score - score >= 5;

  /// Document shape for users/{uid}/screenings (takenAt added by the caller
  /// as a server timestamp).
  Map<String, Object> toFirestore() => {
        'instrument': instrument.id,
        'answers': answers,
        'score': score,
        'severity': severity.label,
      };
}
