import 'package:flutter/material.dart';
import '../../models/question_model.dart';
import '../../data/mood_question_bank.dart';
import 'mood_assessment_result_screen.dart';

class MoodAssessmentScreen extends StatefulWidget {
  final String moodType;

  const MoodAssessmentScreen({super.key, required this.moodType});

  @override
  MoodAssessmentScreenState createState() => MoodAssessmentScreenState();
}

class MoodAssessmentScreenState extends State<MoodAssessmentScreen> {
  late List<QuestionModel> questions;
  List<int?> selectedAnswers = List.filled(9, null);

  @override
  void initState() {
    super.initState();
    questions = moodQuestionBank[widget.moodType]!;
  }

  int calculateScore() {
    int score = 0;
    for (var answerIndex in selectedAnswers) {
      if (answerIndex != null) {
        score += 3 - answerIndex; // 0th option = 3 pts, 1st = 2, etc.
      }
    }
    return score;
  }

  void handleSubmit() {
    if (selectedAnswers.contains(null)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Please answer all questions.')));
      return;
    }

    int finalScore = calculateScore();

    // Depression question 9 ("life is not worth living"): any answer other
    // than "Never" is a risk answer and must lead to the help card.
    final riskAnswered = widget.moodType == 'Depression' &&
        selectedAnswers.length > 8 &&
        selectedAnswers[8] != 0;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => MoodAssessmentResultScreen(
              moodType: widget.moodType,
              score: finalScore,
              riskAnswered: riskAnswered,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.moodType} Assessment')),
      body: ListView.builder(
        itemCount: questions.length,
        itemBuilder: (context, index) {
          final question = questions[index];

          return Card(
            margin: const EdgeInsets.all(8),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Q${index + 1}: ${question.question}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(4, (optionIndex) {
                    return RadioListTile<int>(
                      title: Text(question.options[optionIndex]),
                      value: optionIndex,
                      groupValue: selectedAnswers[index],
                      onChanged: (value) {
                        setState(() {
                          selectedAnswers[index] = value!;
                        });
                      },
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(12.0),
        child: ElevatedButton(
          onPressed: handleSubmit,
          child: const Text('Submit Assessment'),
        ),
      ),
    );
  }
}
