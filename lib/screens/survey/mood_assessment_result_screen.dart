/* /* /* import 'package:flutter/material.dart';
import 'package:mindmate/screens/survey/mood_suggestion_screen.dart';
import 'package:mindmate/utils/radar_chart_widget.dart';

class MoodAssessmentResultScreen extends StatelessWidget {
  final Map<String, int> moodScores;

  const MoodAssessmentResultScreen({super.key, required this.moodScores});

  @override
  Widget build(BuildContext context) {
    final highestMood =
        moodScores.entries.reduce((a, b) => a.value > b.value ? a : b).key;

    return Scaffold(
      appBar: AppBar(title: const Text('Assessment Result')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text(
              'Your Mood Radar',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(child: RadarChartWidget(moodScores: moodScores)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.tips_and_updates),
              label: const Text('View Suggestions'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MoodSuggestionScreen(mood: mood, score: score),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
} */

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mindmate/utils/radar_chart_widget.dart';
import 'mood_suggestion_screen.dart';

class MoodAssessmentResultScreen extends StatelessWidget {
  const MoodAssessmentResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> args = Get.arguments;
    final String mood = args['mood'] ?? 'Mood';
    final int score = args['score'] ?? 0;
    final String suggestion = args['suggestion'] ?? 'No suggestion available';

    final moodScores = {mood: score};

    return Scaffold(
      appBar: AppBar(title: Text('$mood Result')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text(
              'Assessment Summary',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            RadarChartWidget(moodScores: moodScores),
            const SizedBox(height: 20),
            Text('Your Score: $score', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 10),
            Text(
              suggestion,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                Get.to(() => MoodSuggestionScreen(mood: mood, score: score));
              },
              child: const Text('See Detailed Suggestions'),
            ),
          ],
        ),
      ),
    );
  }
}
 */

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';
import 'package:mindmate/utils/radar_chart_widget.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:fluttertoast/fluttertoast.dart';

class MoodAssessmentResultScreen extends StatefulWidget {
  final String moodType;
  final Map<String, int> subdomainScores;

  const MoodAssessmentResultScreen({
    Key? key,
    required this.moodType,
    required this.subdomainScores,
  }) : super(key: key);

  @override
  State<MoodAssessmentResultScreen> createState() =>
      _MoodAssessmentResultScreenState();
}

class _MoodAssessmentResultScreenState
    extends State<MoodAssessmentResultScreen> {
  final ScreenshotController screenshotController = ScreenshotController();

  Future<void> _saveChart() async {
    final Uint8List? imageBytes = await screenshotController.capture();
    if (imageBytes != null) {
      final result = await ImageGallerySaver.saveImage(
        imageBytes,
        quality: 100,
        name: "${widget.moodType}_radar_chart",
      );
      if (result['isSuccess']) {
        Fluttertoast.showToast(msg: 'Chart saved to gallery');
      } else {
        Fluttertoast.showToast(msg: 'Failed to save chart');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final moodName = widget.moodType;
    final scores = widget.subdomainScores;

    return Scaffold(
      appBar: AppBar(
        title: Text('$moodName Assessment Result'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _saveChart,
            tooltip: 'Download Radar Chart',
          ),
        ],
      ),
      body: Center(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Screenshot(
              controller: screenshotController,
              child: RadarChartWidget(subdomainScores: scores),
            ),
            const SizedBox(height: 30),
            const Text(
              'Focus Areas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            ...scores.entries.map((entry) {
              return ListTile(
                leading: const Icon(Icons.circle, size: 12),
                title: Text('${entry.key}'),
                trailing: Text('${entry.value} / 10'),
              );
            }).toList(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
 */

// mood_assessment_result_screen.dart
/* import 'package:flutter/material.dart';
import 'package:mindmate/utils/radar_chart_widget.dart';
import 'mood_suggestion_screen.dart';

class MoodAssessmentResultScreen extends StatelessWidget {
  final String moodType;
  final Map<String, int> subdomainScores;

  const MoodAssessmentResultScreen({
    super.key,
    required this.moodType,
    required this.subdomainScores,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$moodType Assessment Result'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 10),
            Text(
              "Your Focus Areas in $moodType",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            RadarChartWidget(subdomainScores: subdomainScores),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => MoodSuggestionScreen(
                          moodType: moodType,
                          scores: subdomainScores,
                        ),
                  ),
                );
              },
              child: const Text("Get Suggestions"),
            ),
          ],
        ),
      ),
    );
  }
}
 */

import 'package:flutter/material.dart';
import 'package:mindmate/utils/radar_chart_widget.dart';
import 'mood_suggestion_screen.dart';

class MoodAssessmentResultScreen extends StatelessWidget {
  final String moodType;
  final Map<String, int> subdomainScores;

  const MoodAssessmentResultScreen({
    super.key,
    required this.moodType,
    required this.subdomainScores,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$moodType Assessment Result'),
        backgroundColor: Colors.blueAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              'Here’s how you did on various subdomains:',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            RadarChartWidget(moodScores: subdomainScores),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.lightbulb),
              label: const Text('View Suggestions'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => MoodSuggestionScreen(
                          moodType: moodType,
                          scores: subdomainScores,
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
