import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  group('PHQ-9', () {
    test('has 9 items scored 0-27', () {
      expect(Instrument.phq9.items, hasLength(9));
      expect(Instrument.phq9.maxScore, 27);
    });

    test('severity bands follow the published cut-offs', () {
      final cases = {
        0: Severity.minimal,
        4: Severity.minimal,
        5: Severity.mild,
        9: Severity.mild,
        10: Severity.moderate,
        14: Severity.moderate,
        15: Severity.moderatelySevere,
        19: Severity.moderatelySevere,
        20: Severity.severe,
        27: Severity.severe,
      };
      cases.forEach(
        (score, severity) => expect(
          Instrument.phq9.severityFor(score),
          severity,
          reason: '$score',
        ),
      );
    });

    test('scores the sum of answers', () {
      final r = ScreeningResult(Instrument.phq9, [1, 1, 0, 2, 1, 0, 0, 1, 0]);
      expect(r.score, 6);
      expect(r.severity, Severity.mild);
    });

    test(
      'any answer on item 9 opens the safety check, even at a low score',
      () {
        final r = ScreeningResult(Instrument.phq9, [0, 0, 0, 0, 0, 0, 0, 0, 1]);
        expect(r.score, 1);
        expect(r.needsSafetyCheck, isTrue);
        expect(
          ScreeningResult(Instrument.phq9, List.filled(9, 0)).needsSafetyCheck,
          isFalse,
        );
      },
    );

    test('a rise of 5+ points is a meaningful change', () {
      final before = ScreeningResult(Instrument.phq9, [
        1,
        1,
        1,
        1,
        0,
        0,
        0,
        0,
        0,
      ]);
      final after = ScreeningResult(Instrument.phq9, [
        2,
        2,
        2,
        1,
        1,
        1,
        0,
        0,
        0,
      ]);
      expect(after.meaningfullyWorseThan(before), isTrue);
      expect(before.meaningfullyBetterThan(after), isTrue);
    });

    test('rejects the wrong number of answers or out-of-range answers', () {
      expect(
        () => ScreeningResult(Instrument.phq9, [0, 0]),
        throwsArgumentError,
      );
      expect(
        () => ScreeningResult(Instrument.phq9, [4, 0, 0, 0, 0, 0, 0, 0, 0]),
        throwsArgumentError,
      );
    });

    test('Firestore document matches the security rules', () {
      final doc =
          ScreeningResult(Instrument.phq9, [
            3,
            3,
            3,
            3,
            3,
            3,
            3,
            3,
            3,
          ]).toFirestore();
      expect(doc, {
        'instrument': 'PHQ9',
        'answers': List.filled(9, 3),
        'score': 27,
        'severity': 'severe',
      });
    });
  });

  group('GAD-7', () {
    test('has 7 items and tops out at severe from 15', () {
      expect(Instrument.gad7.items, hasLength(7));
      expect(Instrument.gad7.severityFor(14), Severity.moderate);
      expect(Instrument.gad7.severityFor(15), Severity.severe);
      expect(Instrument.gad7.severityFor(21), Severity.severe);
    });
    test('never asks the PHQ-9 safety question', () {
      expect(
        ScreeningResult(Instrument.gad7, List.filled(7, 3)).needsSafetyCheck,
        isFalse,
      );
    });
    test('ids round-trip', () {
      expect(InstrumentInfo.fromId('GAD7'), Instrument.gad7);
      expect(() => InstrumentInfo.fromId('X'), throwsArgumentError);
    });
  });
}
