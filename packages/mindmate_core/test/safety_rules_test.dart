import 'dart:convert';
import 'dart:io';

import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  final rules = SafetyRules.fromJson(
    jsonDecode(File('../../shared/safety/phrases.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final cases =
      (jsonDecode(File('../../shared/safety/cases.json').readAsStringSync())
              as Map<String, dynamic>)['cases']
          as List;

  group('shared cases (must match the server)', () {
    for (final c in cases) {
      final text = (c as List)[0] as String;
      final level = c[1] as String;
      test(
        '$text -> $level',
        () => expect(rules.check(text).level.name, level),
      );
    }
  });

  test('normalise keeps Devanagari and strips punctuation', () {
    expect(SafetyRules.normalise('  Hello!!  मरना?? '), ' hello मरना ');
  });

  test('matches are reported so the app can explain', () {
    expect(rules.check('I want to die').matches, contains('want to die'));
  });
}
