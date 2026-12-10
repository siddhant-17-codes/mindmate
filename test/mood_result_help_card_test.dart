import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/screens/survey/mood_assessment_result_screen.dart';
import 'package:mindmate/widgets/help_card.dart';

void main() {
  Widget host({required bool risk}) => MaterialApp(
    home: MoodAssessmentResultScreen(
      moodType: 'Depression',
      score: 24,
      riskAnswered: risk,
    ),
  );

  testWidgets('a risk answer shows the help card, not a reassuring message', (
    tester,
  ) async {
    await tester.pumpWidget(host(risk: true));
    await tester.pump(const Duration(seconds: 2));

    expect(find.byType(HelpCard), findsOneWidget);
    expect(find.textContaining('resilience'), findsNothing);
  });

  testWidgets('no risk answer shows no help card', (tester) async {
    await tester.pumpWidget(host(risk: false));
    await tester.pump(const Duration(seconds: 2));

    expect(find.byType(HelpCard), findsNothing);
  });
}
