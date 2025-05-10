/* // mood_suggestion_screen.dart
import 'package:flutter/material.dart';
import '../../data/mood_suggestion_data.dart';

class MoodSuggestionScreen extends StatelessWidget {
  final String moodType;
  final int score;

  const MoodSuggestionScreen({
    super.key,
    required this.moodType,
    required this.score,
  });

  String getSuggestion() {
    final suggestions = moodSuggestions[moodType] ?? [];
    for (var item in suggestions) {
      final range = item['range']!.split('-').map((e) => int.parse(e)).toList();
      if (score >= range[0] && score <= range[1]) {
        return item['suggestion']!;
      }
    }
    return "No suggestions found.";
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = getSuggestion();

    return Scaffold(
      appBar: AppBar(title: Text('$moodType Suggestions')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FadeTransition(
              opacity: AlwaysStoppedAnimation(1.0),
              child: Text(
                'Suggested Steps for $moodType',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 20),
            FadeTransition(
              opacity: AlwaysStoppedAnimation(0.8),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: AlwaysStoppedAnimation(1.0),
                    curve: Curves.easeInOut,
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    color: Colors.purple[50],
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 6,
                        color: Colors.black12,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    suggestion,
                    style: TextStyle(fontSize: 18, color: Colors.black87),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
 */

/* // mood_suggestion_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mindmate/utils/mood_utils.dart';

class MoodSuggestionScreen extends StatelessWidget {
  const MoodSuggestionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Fetch arguments
    final args = Get.arguments;
    final int totalScore = args['totalScore'] ?? 0;
    final String moodType = args['moodType'] ?? '';

    // Get the suggestion using utility function
    String suggestion = getSuggestionForMood(moodType, totalScore);

    return Scaffold(
      appBar: AppBar(title: Text('Suggestions for $moodType')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              suggestion,
              style: TextStyle(fontSize: 18),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // You can implement further actions like guiding the user to appropriate features
              },
              child: const Text('Start Suggested Activities'),
            ),
          ],
        ),
      ),
    );
  }
}
 */

import 'package:flutter/material.dart';

class MoodSuggestionScreen extends StatelessWidget {
  final String moodType;
  final int score;

  const MoodSuggestionScreen({
    super.key,
    required this.moodType,
    required this.score,
  });

  // A function to return suggestions based on the score
  List<String> _getSuggestions(int score) {
    if (score >= 24) {
      return [
        'Continue maintaining a positive mindset!',
        'Keep practicing stress-relief activities.',
        'Consider journaling about positive experiences.',
      ];
    } else if (score >= 18) {
      return [
        'Try engaging in more self-care activities.',
        'Consider practicing mindfulness and relaxation techniques.',
        'Exercise regularly to help manage stress and anxiety.',
      ];
    } else if (score >= 12) {
      return [
        'It might help to talk to someone you trust.',
        'Consider using guided meditation or deep breathing exercises.',
        'Try some light physical activity or yoga.',
      ];
    } else {
      return [
        'Consider reaching out to a therapist or counselor.',
        'Try some mood-lifting activities like listening to music or going for a walk.',
        'Practice mindfulness techniques and consider journaling your thoughts.',
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get suggestions based on the score
    List<String> suggestions = _getSuggestions(score);

    return Scaffold(
      appBar: AppBar(title: Text('$moodType Suggestions')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Suggestions for you based on your $moodType score:',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ...suggestions.map((suggestion) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  '• $suggestion',
                  style: const TextStyle(fontSize: 18),
                ),
              );
            }),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () {
                // You can add further navigation or actions here if needed
                Navigator.pop(context);
              },
              child: const Text('Back to Assessment'),
            ),
          ],
        ),
      ),
    );
  }
}
