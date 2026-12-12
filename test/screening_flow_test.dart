import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/screens/screening/screening_choice_page.dart';
import 'package:mindmate/screens/screening/screening_page.dart';
import 'package:mindmate/screens/screening/screening_result_page.dart';
import 'package:mindmate/widgets/help_card.dart';
import 'package:mindmate_core/mindmate_core.dart';

class _Theme implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

Widget _app(Widget home) => ProviderScope(
  overrides: [themeModeStoreProvider.overrideWithValue(_Theme())],
  child: MaterialApp(home: home),
);

void main() {
  Future<List<ScreeningResult>> runScreening(
    WidgetTester tester,
    Instrument instrument,
    List<int> answers,
  ) async {
    final saved = <ScreeningResult>[];
    await tester.pumpWidget(
      _app(
        ScreeningPage(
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
    // The help card comes before the score.
    expect(
      tester.getTopLeft(find.byType(HelpCard)).dy,
      lessThan(tester.getTopLeft(find.byKey(const ValueKey('score'))).dy),
    );
    expect(find.text('Minimal'), findsOneWidget);
    expect(find.textContaining('Keep doing what helps you'), findsNothing);
    expect(saved.single.score, 1);
    expect(saved.single.needsSafetyCheck, isTrue);
  });

  testWidgets('a low PHQ-9 with item 9 at zero shows no help card', (
    tester,
  ) async {
    await runScreening(tester, Instrument.phq9, List.filled(9, 0));

    expect(find.byType(HelpCard), findsNothing);
    expect(find.text('0 of 27'), findsOneWidget);
    expect(find.text('Saved to your account.'), findsOneWidget);
  });

  testWidgets('a severe GAD-7 shows the help card', (tester) async {
    final saved = await runScreening(
      tester,
      Instrument.gad7,
      List.filled(7, 3),
    );

    expect(saved.single.score, 21);
    expect(find.text('21 of 21'), findsOneWidget);
    expect(find.byType(HelpCard), findsOneWidget);
  });

  testWidgets('a failed save still shows the result', (tester) async {
    final result = ScreeningResult(Instrument.gad7, List.filled(7, 1));
    await tester.pumpWidget(
      _app(ScreeningResultPage(result: result, saved: Future.value(false))),
    );
    await tester.pumpAndSettle();

    expect(find.text('7 of 21'), findsOneWidget);
    expect(find.text('Not saved to your account this time.'), findsOneWidget);
  });

  testWidgets('the choice screen says what PHQ-9 and GAD-7 are', (tester) async {
    await tester.pumpWidget(_app(const ScreeningChoicePage()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Patient Health Questionnaire-9'), findsOneWidget);
    expect(
      find.textContaining('Generalized Anxiety Disorder-7'),
      findsOneWidget,
    );
    expect(find.text('Low-mood check'), findsOneWidget);
    expect(find.text('Worry check'), findsOneWidget);
  });
}
