/* // mood_assessment_result_screen.dart
import 'package:flutter/material.dart';
import '../../../utils/animated_score_display.dart';
import 'mood_suggestion_screen.dart';
import '../../utils/animated_page_route.dart';

class MoodAssessmentResultScreen extends StatelessWidget {
  final int totalScore;
  final String moodType;

  const MoodAssessmentResultScreen({
    super.key,
    required this.totalScore,
    required this.moodType,
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$moodType Result')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            AnimatedScoreDisplay(score: totalScore),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              icon: Icon(Icons.arrow_forward),
              label: Text("See Suggestions"),
              onPressed: () {
                Navigator.push(
                  context,
                  AnimatedPageRoute(
                    page: MoodSuggestionScreen(
                      moodType: moodType,
                      score: totalScore,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
 */

// mood_assessment_result_screen.dart
/* import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MoodAssessmentResultScreen extends StatelessWidget {
  const MoodAssessmentResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Fetch arguments
    final args = Get.arguments;
    final int totalScore = args['totalScore'] ?? 0;
    final String moodType = args['moodType'] ?? '';

    return Scaffold(
      appBar: AppBar(title: Text('$moodType Assessment Result')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Your Score: $totalScore', style: TextStyle(fontSize: 24)),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Get.toNamed(
                  '/mood-suggestion',
                  arguments: {'moodType': moodType, 'totalScore': totalScore},
                );
              },
              child: const Text('View Suggestions'),
            ),
          ],
        ),
      ),
    );
  }
} */

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
//import '../../models/question_model.dart';
//import '../../data/mood_question_bank.dart';
import 'mood_suggestion_screen.dart';
import '../../widgets/help_card.dart';

class MoodAssessmentResultScreen extends StatefulWidget {
  final String moodType;
  final int score;

  const MoodAssessmentResultScreen({
    super.key,
    required this.moodType,
    required this.score,
    this.riskAnswered = false,
  });

  /// True when the person gave a risk answer; the screen then shows the help
  /// card and never a reassuring message.
  final bool riskAnswered;

  @override
  MoodAssessmentResultScreenState createState() =>
      MoodAssessmentResultScreenState();
}

class MoodAssessmentResultScreenState
    extends State<MoodAssessmentResultScreen> {
  late double _animatedScore;
  late String _moodDescription;

  @override
  void initState() {
    super.initState();
    _animatedScore = 0.0;
    _moodDescription = widget.riskAnswered
        ? 'Thank you for answering honestly. You do not have to carry this alone.'
        : _getMoodDescription(widget.score);

    // Smooth score animation
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _animateScore();
    });
  }

  void _animateScore() {
    setState(() {
      _animatedScore = widget.score.toDouble();
    });
  }

  String _getMoodDescription(int score) {
    if (score >= 24) {
      return 'Your mood shows strong resilience!';
    } else if (score >= 18) {
      return 'You are managing well, but some areas need attention.';
    } else if (score >= 12) {
      return 'Consider focusing on certain aspects to improve well-being.';
    } else {
      return 'Your mood indicates a need for focused attention on mental health.';
    }
  }

  void _navigateToSuggestions() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => MoodSuggestionScreen(
              moodType: widget.moodType,
              score: widget.score,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.moodType} Assessment Result')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Your ${widget.moodType} Score:',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            AnimatedDefaultTextStyle(
              style: TextStyle(
                fontSize: 50,
                fontWeight: FontWeight.bold,
                color: Colors.blueAccent,
              ),
              duration: const Duration(seconds: 1),
              child: Text(_animatedScore.toStringAsFixed(0)),
            ),
            const SizedBox(height: 20),
            Text(
              _moodDescription,
              style: const TextStyle(fontSize: 18, fontStyle: FontStyle.italic),
              textAlign: TextAlign.center,
            ),
            if (widget.riskAnswered) ...[
              const SizedBox(height: 24),
              const HelpCard(),
            ],
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _navigateToSuggestions,
              child: const Text('Get Suggestions'),
            ),
          ],
        ),
      ),
    );
  }
}
