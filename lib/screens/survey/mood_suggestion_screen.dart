/* /* import 'package:flutter/material.dart';

class MoodSuggestionScreen extends StatelessWidget {
  final String topMood;

  const MoodSuggestionScreen({super.key, required this.topMood});

  @override
  Widget build(BuildContext context) {
    final suggestion = moodSuggestions[topMood] ?? 'No suggestions available.';

    return Scaffold(
      appBar: AppBar(title: Text('Suggestions for $topMood')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(suggestion, style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}

final Map<String, String> moodSuggestions = {
  'Anxiety':
      'Try deep breathing, journaling, and limiting caffeine. Talk to a therapist if needed.',
  'Depression':
      'Engage in small positive activities. Maintain a routine. Don’t isolate yourself.',
  'Anger':
      'Practice mindfulness, take timeouts, and reflect before responding.',
  'Sleep Disturbance':
      'Create a sleep routine, avoid screens before bed, and practice relaxation techniques.',
  'Panic Disorder':
      'Use grounding techniques and breathing exercises. Seek therapy if recurring.',
  'Resilience':
      'You’re doing well! Keep a gratitude journal and support others to build resilience.',
  'Heartbreak':
      'Give yourself time to heal, connect with supportive people, and express your emotions constructively.',
};
 */

import 'package:flutter/material.dart';

class MoodSuggestionScreen extends StatelessWidget {
  final String mood;
  final int score;

  const MoodSuggestionScreen({
    super.key,
    required this.mood,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    String suggestion;

    if (score <= 9) {
      suggestion = 'You’re doing fine. Maintain a healthy routine!';
    } else if (score <= 18) {
      suggestion =
          'Mild symptoms detected. Consider mindfulness or journaling.';
    } else {
      suggestion =
          'You may benefit from professional support. Talk to a counselor or therapist.';
    }

    return Scaffold(
      appBar: AppBar(title: Text('$mood Suggestions')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(suggestion, style: const TextStyle(fontSize: 18)),
      ),
    );
  }
}
 */

// mood_suggestion_screen.dart
/* import 'package:flutter/material.dart';

class MoodSuggestionScreen extends StatelessWidget {
  final String moodType;
  final Map<String, double> scores;

  const MoodSuggestionScreen({
    super.key,
    required this.moodType,
    required this.scores,
  });

  List<Widget> _buildSuggestions() {
    List<Widget> suggestions = [];
    scores.forEach((key, value) {
      if (value < 15) {
        suggestions.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0),
            child: Text(
              "- Improve your $key. Try mindfulness or journaling exercises.",
            ),
          ),
        );
      }
    });

    if (suggestions.isEmpty) {
      suggestions.add(
        const Padding(
          padding: EdgeInsets.all(8.0),
          child: Text(
            "Great job! You seem to be managing your $moodType well.",
          ),
        ),
      );
    }

    return suggestions;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$moodType Suggestions'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Based on your scores, here are some suggestions:",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ..._buildSuggestions(),
          ],
        ),
      ),
    );
  }
} */

import 'package:flutter/material.dart';

class MoodSuggestionScreen extends StatelessWidget {
  final String moodType;
  final Map<String, int> scores;

  const MoodSuggestionScreen({
    super.key,
    required this.moodType,
    required this.scores,
  });

  List<String> generateSuggestions() {
    List<String> suggestions = [];

    scores.forEach((domain, score) {
      if (score <= 10) {
        suggestions.add("Try focusing more on $domain – it's currently low.");
      } else if (score <= 20) {
        suggestions.add(
          "You're doing okay in $domain, but there's room to grow.",
        );
      } else {
        suggestions.add("Great job in $domain – keep it up!");
      }
    });

    return suggestions;
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = generateSuggestions();

    return Scaffold(
      appBar: AppBar(
        title: Text('$moodType Suggestions'),
        backgroundColor: Colors.blueAccent,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: suggestions.length,
        itemBuilder: (context, index) {
          return Card(
            elevation: 2,
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(suggestions[index]),
            ),
          );
        },
      ),
    );
  }
}
