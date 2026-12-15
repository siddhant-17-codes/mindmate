import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/controllers/splash_hold.dart';

void main() {
  test('a fast start waits out the rest of the minimum', () {
    expect(
      splashWait(const Duration(milliseconds: 900), reduceMotion: false),
      const Duration(milliseconds: 1300),
    );
  });

  test('a slow start does not wait any longer', () {
    expect(
      splashWait(const Duration(seconds: 3), reduceMotion: false),
      Duration.zero,
    );
    expect(splashWait(splashMinimum, reduceMotion: false), Duration.zero);
  });

  test('reduced motion never waits', () {
    expect(splashWait(Duration.zero, reduceMotion: true), Duration.zero);
  });

  test('the minimum is longer than the moonrise itself', () {
    expect(splashMinimum, greaterThan(const Duration(milliseconds: 1600)));
  });
}
