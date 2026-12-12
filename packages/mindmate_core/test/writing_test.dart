import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  test('every purpose has an id, a title and a known look', () {
    final ids = <String>{};
    for (final p in writingPurposes) {
      expect(ids.add(p.id), isTrue, reason: 'duplicate ${p.id}');
      expect(p.title, isNotEmpty);
      expect(p.blurb, isNotEmpty);
      expect(writingFonts, contains(p.style.font));
      expect(writingPapers, contains(p.style.paper));
      for (final s in p.sections) {
        expect(s.title, isNotEmpty);
        expect(s.hint, isNotEmpty);
      }
    }
    expect(writingPurposes.first.id, 'free');
  });

  test('a purpose is found by id, an unknown id gives the free page', () {
    expect(purposeById('poem').title, 'Poem or shayari');
    expect(purposeById('gone').id, 'free');
  });

  test('the poem purpose is centred in the poem font', () {
    final s = purposeById('poem').style;
    expect(s.align, 'center');
    expect(s.font, 'poem');
  });

  test('template answers become headed paragraphs, blanks left out', () {
    final p = purposeById('feeling');

    final text = composeWriting(p, ['Tired', '  ', 'Sleep']);

    expect(
      text,
      'What I am feeling\nTired\n\nWhat it might need\nSleep',
    );
    expect(composeWriting(p, ['', '', '']), isEmpty);
  });

  test('an unsent letter is titled by who it is to', () {
    expect(letterTitle(' Maa '), 'Unsent letter to Maa');
    expect(letterTitle(' '), 'Unsent letter');
  });

  test('the spark is the same all day and there are enough of them', () {
    expect(writingSparks.length, greaterThanOrEqualTo(30));
    expect(writingSparks.toSet().length, writingSparks.length);
    final a = sparkForDay(DateTime(2026, 12, 13, 1));
    final b = sparkForDay(DateTime(2026, 12, 13, 23));
    expect(a, b);
    expect(sparkForDay(DateTime(2026, 12, 14)), isNot(a));
  });

  test('a shuffle never gives the same spark twice in a row', () {
    for (var i = 0; i < writingSparks.length; i++) {
      expect(nextSpark(writingSparks[i], i), isNot(writingSparks[i]));
    }
  });
}
