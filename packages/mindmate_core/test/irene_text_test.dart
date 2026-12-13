import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  group('ireneSpans', () {
    test('double stars become bold, without the stars', () {
      expect(
        ireneSpans('Here is one: **"You are stronger than you think."**'),
        [
          const IreneSpan('Here is one: '),
          const IreneSpan('"You are stronger than you think."', bold: true),
        ],
      );
    });

    test('single stars and underscores become italic', () {
      expect(ireneSpans('*"Keep going."* — someone wise'), [
        const IreneSpan('"Keep going."', italic: true),
        const IreneSpan(' — someone wise'),
      ]);
      expect(ireneSpans('that is _okay_ to feel'), [
        const IreneSpan('that is '),
        const IreneSpan('okay', italic: true),
        const IreneSpan(' to feel'),
      ]);
    });

    test('half a pair, as while a reply streams in, is dropped', () {
      expect(ireneSpans('I hear you. **This'), [
        const IreneSpan('I hear you. This'),
      ]);
      expect(ireneSpans('*Keep going'), [const IreneSpan('Keep going')]);
    });

    test('a star between spaces, and underscores inside words, stay', () {
      expect(ireneSpans('5 * 3 is 15'), [const IreneSpan('5 * 3 is 15')]);
      expect(ireneSpans('my_file_name'), [const IreneSpan('my_file_name')]);
    });

    test('code ticks are removed, the words kept', () {
      expect(ireneSpans('try `box breathing`'), [
        const IreneSpan('try box breathing'),
      ]);
    });

    test('plain text is returned as one span, trimmed', () {
      expect(ireneSpans('  That sounds heavy.  '), [
        const IreneSpan('That sounds heavy.'),
      ]);
    });
  });

  group('ireneBlocks', () {
    test('paragraphs split on blank lines; lines inside one are joined', () {
      final blocks = ireneBlocks('First line\nstill first.\n\n\n\nSecond.');
      expect(blocks.map((b) => b.text), ['First line still first.', 'Second.']);
      expect(blocks.every((b) => b.kind == IreneBlockKind.paragraph), isTrue);
    });

    test('lists keep their order and lose their marks', () {
      final blocks = ireneBlocks(
        'A few ideas:\n- **Breathe:** slowly\n* Walk\n1. One\n2) Two',
      );
      expect(blocks.map((b) => b.kind), [
        IreneBlockKind.paragraph,
        IreneBlockKind.bullet,
        IreneBlockKind.bullet,
        IreneBlockKind.numbered,
        IreneBlockKind.numbered,
      ]);
      expect(blocks[1].spans, [
        const IreneSpan('Breathe:', bold: true),
        const IreneSpan(' slowly'),
      ]);
      expect(blocks[4].marker, '2.');
      expect(blocks[4].text, 'Two');
    });

    test('a line starting with emphasis is not a list item', () {
      final blocks = ireneBlocks('*Really* tired today');
      expect(blocks.single.kind, IreneBlockKind.paragraph);
      expect(
        blocks.single.spans.first,
        const IreneSpan('Really', italic: true),
      );
    });

    test('quotes over several lines become one quote', () {
      final blocks = ireneBlocks('> You are\n> enough.\n\nKeep that.');
      expect(blocks.first.kind, IreneBlockKind.quote);
      expect(blocks.first.text, 'You are enough.');
      expect(blocks.last.text, 'Keep that.');
    });

    test('headings become bold lines; rules and fences disappear', () {
      final blocks = ireneBlocks(
        '## A thought\n---\n```\nBe kind to you.\n```',
      );
      expect(blocks.map((b) => b.text), ['A thought', 'Be kind to you.']);
      expect(blocks.first.spans.single.bold, isTrue);
    });

    test('empty and whitespace-only replies give no blocks', () {
      expect(ireneBlocks(''), isEmpty);
      expect(ireneBlocks(' \n\n ** '), isEmpty);
    });
  });

  test('ireneTextPlain is what gets copied', () {
    expect(
      ireneTextPlain('**Try this:**\n- breathe\n- *walk*'),
      'Try this:\n\n• breathe\n\n• walk',
    );
  });
}
