import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

String _iso(int y, int m, int d, int h) =>
    DateTime(y, m, d, h).toUtc().toIso8601String();

void main() {
  final now = DateTime(2026, 12, 10, 9);

  test('last opened yesterday: ask', () {
    expect(
      shouldAskDailyPriority(
        signedIn: true,
        lastSeenIso: _iso(2026, 12, 9, 22),
        now: now,
      ),
      isTrue,
    );
  });

  test('last opened earlier today: do not ask', () {
    expect(
      shouldAskDailyPriority(
        signedIn: true,
        lastSeenIso: _iso(2026, 12, 10, 0),
        now: now,
      ),
      isFalse,
    );
  });

  test('exactly one month ago still asks (same day of the month)', () {
    expect(
      shouldAskDailyPriority(
        signedIn: true,
        lastSeenIso: _iso(2026, 11, 10, 9),
        now: now,
      ),
      isTrue,
    );
  });

  test('a year ago on the same date still asks', () {
    expect(
      shouldAskDailyPriority(
        signedIn: true,
        lastSeenIso: _iso(2025, 12, 10, 9),
        now: now,
      ),
      isTrue,
    );
  });

  test('signed out: never ask, whatever the date', () {
    expect(
      shouldAskDailyPriority(
        signedIn: false,
        lastSeenIso: _iso(2026, 12, 1, 9),
        now: now,
      ),
      isFalse,
    );
  });

  test('no recorded visit or an unreadable one: do not ask', () {
    expect(
      shouldAskDailyPriority(signedIn: true, lastSeenIso: null, now: now),
      isFalse,
    );
    expect(
      shouldAskDailyPriority(signedIn: true, lastSeenIso: 'garbage', now: now),
      isFalse,
    );
  });
}
