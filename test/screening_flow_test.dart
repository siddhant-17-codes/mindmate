import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/screens/screening/screening_page.dart';
import 'package:mindmate/screens/screening/screening_result_page.dart';
import 'package:mindmate/widgets/help_card.dart';
import 'package:mindmate_core/mindmate_core.dart';

void main() {
  Future<List<ScreeningResult>> runScreening(
    WidgetTester tester,
    Instrument instrument,
    List<int> answers,
  ) async {
    final saved = <ScreeningResult>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ScreeningPage(
          instrument: instrument,
          save: (r) async {
            saved.add(r);
            return true;
          },
        ),
      ),
    );
    for (final a in answers) {
      await tester.ensureVisible(find.byKey(ValueKey('answer-$a')));
      await tester.tap(find.byKey(ValueKey('answer-$a')));
      await tester.pumpAndSettle();
    }
    return saved;
  }

  testWidgets('PHQ-9 item 9 above "Not at all" shows the help card first', (
    tester,
  ) async {
    final saved = await runScreening(tester, Instrument.phq9, [
      0, 0, 0, 0, 0, 0, 0, 0, 1, //
    ]);

    expect(find.byType(ScreeningResultPage), findsOneWidget);
    expect(find.byType(HelpCard), findsOneWidget);
    expect(find.text('Level: minimal'), findsOneWidget);
    expect(find.textContaining('Keep doing what helps you'), findsNothing);
    expect(saved.single.score, 1);
    expect(saved.single.needsSafetyCheck, isTrue);
  });

  testWidgets('a low PHQ-9 with item 9 at zero shows no help card', (
    tester,
  ) async {
    await runScreening(tester, Instrument.phq9, List.filled(9, 0));

    expect(find.byType(HelpCard), findsNothing);
    expect(find.text('Score: 0 of 27'), findsOneWidget);
    expect(find.text('Saved to your account.'), findsOneWidget);
  });

  testWidgets('a severe GAD-7 shows the help card', (tester) async {
    final saved = await runScreening(
      tester,
      Instrument.gad7,
      List.filled(7, 3),
    );

    expect(saved.single.score, 21);
    expect(find.text('Level: severe'), findsOneWidget);
    expect(find.byType(HelpCard), findsOneWidget);
  });

  testWidgets('a failed save still shows the result', (tester) async {
    final result = ScreeningResult(Instrument.gad7, List.filled(7, 1));
    await tester.pumpWidget(
      MaterialApp(
        home: ScreeningResultPage(result: result, saved: Future.value(false)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Score: 7 of 21'), findsOneWidget);
    expect(find.text('Not saved to your account this time.'), findsOneWidget);
  });
}
