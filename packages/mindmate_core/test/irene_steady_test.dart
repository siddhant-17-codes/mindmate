import 'dart:convert';
import 'dart:io';

import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  final bank = SteadyBank.fromJson(
    jsonDecode(File('../../shared/irene/responses.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final cases =
      (jsonDecode(File('../../shared/irene/cases.json').readAsStringSync())
              as Map<String, dynamic>)['cases']
          as List;

  SteadyTurn u(String t) => SteadyTurn('user', t);
  SteadyTurn a(String t) => SteadyTurn('assistant', t);

  group('shared cases (must match the server exactly)', () {
    for (final c in cases) {
      final text = c['text'] as String;
      test(text, () {
        final r = bank.reply([u(text)]);
        expect(r.situation, c['situation']);
        expect(r.text, c['reply']);
      });
    }
  });

  test('the bank has about a hundred situations in three languages', () {
    expect(bank.situations.length, greaterThanOrEqualTo(100));
    for (final s in bank.situations) {
      for (final lang in SteadyLang.values) {
        expect(s.replies[lang], isNotEmpty, reason: '${s.id} ${lang.name}');
      }
    }
  });

  test('nothing that fits well gets an open question', () {
    final r = bank.reply([u('purple bananas on the moon')]);
    expect(r.situation, isNull);
    expect(bank.openQuestion[SteadyLang.en], contains(r.text));
  });

  test('the latest message leads; history fills in when it is vague', () {
    expect(
      bank.match([
        u('I failed my exam'),
        a('Sorry.'),
        u('and my sister laughed'),
      ])?.id,
      'sibling',
    );
    expect(
      bank.match([
        u('I failed my exam'),
        a('Sorry.'),
        u('it happened again'),
      ])?.id,
      'exam_failed',
    );
  });

  test('does not repeat a reply already given', () {
    final first = bank.reply([u('I feel so lonely')]).text;
    final second =
        bank.reply([
          u('I feel so lonely'),
          a(first),
          u('I feel so lonely'),
        ]).text;
    expect(second, isNot(first));
  });

  test('the crisis reply is the fixed text from the server', () {
    expect(bank.crisisReply, contains('14416'));
    expect(bank.crisisReply, startsWith("I'm really glad you told me."));
  });

  test('hash matches the server', () {
    expect(SteadyBank.stableHash('abc'), 440920331);
  });

  test('language detection', () {
    expect(bank.detectLang('मुझे नींद नहीं आती'), SteadyLang.hi);
    expect(bank.detectLang('mujhe neend nahi aati yaar'), SteadyLang.hinglish);
    expect(bank.detectLang('I cannot sleep'), SteadyLang.en);
  });
}
