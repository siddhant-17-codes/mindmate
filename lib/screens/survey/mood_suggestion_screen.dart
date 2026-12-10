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
