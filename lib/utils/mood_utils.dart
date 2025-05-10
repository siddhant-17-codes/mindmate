// mood_utils.dart

import 'package:mindmate/data/mood_suggestion_data.dart';

/// Gets the suggestion based on mood type and assessment score.
String getSuggestionForMood(String moodType, int score) {
  if (!moodSuggestions.containsKey(moodType)) {
    return 'No suggestion available for this mood type.';
  }

  final suggestions = moodSuggestions[moodType]!;

  for (final item in suggestions) {
    final range = item['range']!;
    final bounds = range.split('-');
    final lower = int.tryParse(bounds[0]) ?? 0;
    final upper = int.tryParse(bounds[1]) ?? 0;

    if (score >= lower && score <= upper) {
      return item['suggestion']!;
    }
  }

  return 'No specific suggestion found for this score.';
}
