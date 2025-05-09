import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/mood_question_bank.dart'; // Adjust path as needed

class MoodAssessmentScreen extends StatefulWidget {
  const MoodAssessmentScreen({super.key});

  @override
  State<MoodAssessmentScreen> createState() => _MoodAssessmentScreenState();
}

class _MoodAssessmentScreenState extends State<MoodAssessmentScreen> {
  late String mood;
  int currentQuestionIndex = 0;
  List<int> selectedOptions = List.filled(
    9,
    -1,
  ); // Track selected options (0–3)
  late List<Map<String, dynamic>> questions;

  @override
  void initState() {
    super.initState();
    mood = Get.arguments ?? 'Mood';
    questions =
        moodQuestionBank[mood] ??
        List.generate(
          9,
          (index) => {
            'question': 'Sample question ${index + 1} for $mood?',
            'options': ['Option A', 'Option B', 'Option C', 'Option D'],
          },
        );
  }

  void _nextQuestion() {
    if (selectedOptions[currentQuestionIndex] == -1) return;

    if (currentQuestionIndex < 8) {
      setState(() {
        currentQuestionIndex++;
      });
    } else {
      _submitAssessment();
    }
  }

  void _submitAssessment() {
    int totalScore = selectedOptions.fold(0, (sum, value) => sum + value);
    String suggestion;

    if (totalScore <= 9) {
      suggestion = 'You seem to be doing well. Keep it up!';
    } else if (totalScore <= 18) {
      suggestion = 'Mild symptoms detected. Try relaxation techniques.';
    } else {
      suggestion = 'You may benefit from talking to a Specialist.';
    }

    Get.offNamed(
      '/mood-assessment-result',
      arguments: {'mood': mood, 'score': totalScore, 'suggestion': suggestion},
    );
  }

  @override
  Widget build(BuildContext context) {
    final question = questions[currentQuestionIndex];

    return Scaffold(
      appBar: AppBar(title: Text('$mood Assessment')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              'Question ${currentQuestionIndex + 1} of 9',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Text(question['question'], style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            ...List.generate(4, (index) {
              return RadioListTile<int>(
                value: index,
                groupValue: selectedOptions[currentQuestionIndex],
                title: Text(question['options'][index]),
                onChanged: (value) {
                  setState(() {
                    selectedOptions[currentQuestionIndex] = value!;
                  });
                },
              );
            }),
            const Spacer(),
            ElevatedButton(
              onPressed: _nextQuestion,
              child: Text(currentQuestionIndex == 8 ? 'Submit' : 'Next'),
            ),
          ],
        ),
      ),
    );
  }
}
