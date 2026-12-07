// The default counter test was left over from `flutter create`; this app has no
// counter and needs Firebase to start, so it could never pass. These tests cover
// logic that runs without Firebase.
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/data/mood_suggestion_data.dart';
import 'package:mindmate/utils/mood_utils.dart';

void main() {
  group('getSuggestionForMood', () {
    test('unknown mood type says so', () {
      expect(getSuggestionForMood('Nope', 5), 'No suggestion available for this mood type.');
    });

    test('a score picks the suggestion for its range', () {
      final first = moodSuggestions['Anxiety']!.first;
      expect(getSuggestionForMood('Anxiety', 0), first['suggestion']);
      expect(getSuggestionForMood('Anxiety', 10), first['suggestion']);
    });

    test('every range is well formed and the ranges leave no gaps', () {
      for (final entry in moodSuggestions.entries) {
        var expectedLower = 0;
        for (final item in entry.value) {
          final bounds = item['range']!.split('-').map(int.parse).toList();
          expect(bounds, hasLength(2), reason: entry.key);
          expect(bounds[0], expectedLower, reason: '${entry.key}: gap before ${item['range']}');
          expect(bounds[1], greaterThanOrEqualTo(bounds[0]), reason: entry.key);
          expectedLower = bounds[1] + 1;
        }
      }
    });
  });
}
