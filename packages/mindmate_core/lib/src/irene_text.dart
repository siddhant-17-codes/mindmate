/// Turns a reply from a language model into clean text for a chat bubble.
///
/// Models are told to write plain text, but they still slip into markdown:
/// `**bold**`, `*a quote*`, `# headings`, `- lists`, code fences. Shown as
/// typed, those marks read as noise. Here they become real emphasis, bullets
/// and quotes, and any mark left over (often half of a pair, while a reply
/// is still streaming in) is dropped.
library;

/// The kind of one block in a reply.
enum IreneBlockKind { paragraph, bullet, numbered, quote }

/// A run of text with one style.
class IreneSpan {
  const IreneSpan(this.text, {this.bold = false, this.italic = false});

  final String text;
  final bool bold;
  final bool italic;

  @override
  bool operator ==(Object other) =>
      other is IreneSpan &&
      other.text == text &&
      other.bold == bold &&
      other.italic == italic;

  @override
  int get hashCode => Object.hash(text, bold, italic);

  @override
  String toString() => '${bold ? 'B' : ''}${italic ? 'I' : ''}"$text"';
}

/// One paragraph, list item or quote.
class IreneBlock {
  const IreneBlock(this.kind, this.spans, {this.marker, this.source});

  final IreneBlockKind kind;
  final List<IreneSpan> spans;

  /// The number of a numbered item, like "2.".
  final String? marker;

  /// Who a quote is from, like "Rumi".
  final String? source;

  String get text => spans.map((s) => s.text).join();
}

final _bullet = RegExp(r'^\s*[-*•+]\s+');
final _numbered = RegExp(r'^\s*(\d{1,2})[.)]\s+');
final _quote = RegExp(r'^\s*>\s?');
final _heading = RegExp(r'^\s*#{1,6}\s+');
final _rule = RegExp(r'^\s*([-*_])(\s*\1){2,}\s*$');
final _fence = RegExp(r'^\s*```');

/// A line that credits a quote: "— Rumi", "- Maya Angelou".
final _credit = RegExp(r'^\s*[—–―~]+\s*(\S.{0,58})$');

/// Inside a quote, a plain hyphen can credit it too: "> - Rumi".
final _quoteCredit = RegExp(r'^\s*[—–―~-]+\s*(\S.{0,58})$');

/// "Words that stand alone." — Name, on one line.
final _tailCredit = RegExp(
  r'^(.{12,}?[.!?…"”’][*_]*)\s+[—–―]\s*([A-Z\u0900-\u097F~][^!?:;]{1,40})$',
);

/// A paragraph that is one quotation in quotation marks.
final _wholeQuotation = RegExp(r'^[“"](.{20,}?)[”"]$');

bool _isCredit(String line, {bool inQuote = false}) {
  final m = (inQuote ? _quoteCredit : _credit).firstMatch(line);
  if (m == null) return false;
  final who = m.group(1)!.trim();
  return who.split(RegExp(r'\s+')).length <= 6 &&
      !RegExp(r'[.!?]$').hasMatch(who);
}

String _creditName(String line) =>
    _quoteCredit.firstMatch(line)!.group(1)!.trim();

String _unquote(String text) {
  var t = text.trim();
  // Emphasis wrapped around the whole quote adds nothing inside the card.
  final wrapped = RegExp(
    r'^(\*{1,2}|_{1,2})(.+)\1$',
    dotAll: true,
  ).firstMatch(t);
  if (wrapped != null) t = wrapped.group(2)!.trim();
  if (t.length > 2 &&
      (t.startsWith('“') || t.startsWith('"')) &&
      (t.endsWith('”') || t.endsWith('"'))) {
    return t.substring(1, t.length - 1).trim();
  }
  return t;
}

/// The blocks of [raw], ready to show.
List<IreneBlock> ireneBlocks(String raw) {
  final lines = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
  final blocks = <IreneBlock>[];
  final paragraph = <String>[];
  final quote = <String>[];

  IreneBlock quoteBlock(String body, String? source) => IreneBlock(
    IreneBlockKind.quote,
    ireneSpans(_unquote(body)),
    source:
        source == null || source.isEmpty
            ? null
            : ireneSpans(source).map((s) => s.text).join(),
  );

  void flushQuote() {
    if (quote.isEmpty) return;
    final kept = [...quote];
    quote.clear();
    while (kept.isNotEmpty && kept.first.trim().isEmpty) {
      kept.removeAt(0);
    }
    while (kept.isNotEmpty && kept.last.trim().isEmpty) {
      kept.removeLast();
    }
    if (kept.isEmpty) return;
    String? source;
    if (kept.length > 1 && _isCredit(kept.last, inQuote: true)) {
      source = _creditName(kept.removeLast());
      while (kept.isNotEmpty && kept.last.trim().isEmpty) {
        kept.removeLast();
      }
    } else if (kept.length == 1) {
      final tail = _tailCredit.firstMatch(kept.first.trim());
      if (tail != null) {
        kept[0] = tail.group(1)!;
        source = tail.group(2)!.trim();
      }
    }
    blocks.add(quoteBlock(kept.join('\n'), source));
  }

  void flush() {
    if (paragraph.isEmpty) return;
    final text = paragraph.join(' ').trim();
    paragraph.clear();
    if (text.isEmpty) return;
    final whole = _wholeQuotation.firstMatch(text);
    if (whole != null && !whole.group(1)!.contains('"')) {
      blocks.add(quoteBlock(whole.group(1)!, null));
      return;
    }
    final tail = _tailCredit.firstMatch(text);
    if (tail != null && _wholeQuotation.hasMatch(tail.group(1)!)) {
      blocks.add(quoteBlock(tail.group(1)!, tail.group(2)!.trim()));
      return;
    }
    blocks.add(IreneBlock(IreneBlockKind.paragraph, ireneSpans(text)));
  }

  for (final line in lines) {
    final isQuoteLine = _quote.hasMatch(line);
    if (!isQuoteLine) flushQuote();
    if (_fence.hasMatch(line) || _rule.hasMatch(line)) {
      flush();
      continue;
    }
    if (line.trim().isEmpty) {
      flush();
      continue;
    }
    // "— Rumi" straight after a quote credits it.
    final last = blocks.lastOrNull;
    if (!isQuoteLine &&
        paragraph.isEmpty &&
        last != null &&
        last.kind == IreneBlockKind.quote &&
        last.source == null &&
        _isCredit(line)) {
      blocks[blocks.length - 1] = IreneBlock(
        IreneBlockKind.quote,
        last.spans,
        source: _creditName(line),
      );
      continue;
    }
    final number = _numbered.firstMatch(line);
    if (isQuoteLine) {
      flush();
      quote.add(line.replaceFirst(_quote, ''));
    } else if (number != null) {
      flush();
      blocks.add(
        IreneBlock(
          IreneBlockKind.numbered,
          ireneSpans(line.substring(number.end)),
          marker: '${number.group(1)}.',
        ),
      );
    } else if (_bullet.hasMatch(line) && !_startsEmphasis(line)) {
      flush();
      blocks.add(
        IreneBlock(
          IreneBlockKind.bullet,
          ireneSpans(line.replaceFirst(_bullet, '')),
        ),
      );
    } else if (_heading.hasMatch(line)) {
      flush();
      final text = ireneSpans(line.replaceFirst(_heading, ''));
      blocks.add(
        IreneBlock(IreneBlockKind.paragraph, [
          for (final s in text) IreneSpan(s.text, bold: true, italic: s.italic),
        ]),
      );
    } else {
      paragraph.add(line.trim());
    }
  }
  flush();
  flushQuote();
  return [
    for (final b in blocks)
      if (b.text.trim().isNotEmpty) b,
  ];
}

/// "*really*" at the start of a line is emphasis, not a list item.
bool _startsEmphasis(String line) {
  final t = line.trimLeft();
  return t.startsWith('**') || (t.startsWith('*') && !t.startsWith('* '));
}

/// The styled runs of one line of text.
List<IreneSpan> ireneSpans(String text) {
  final out = <IreneSpan>[];
  var bold = false, italic = false;
  final buf = StringBuffer();

  void push() {
    if (buf.isEmpty) return;
    final piece = buf.toString();
    buf.clear();
    final last = out.lastOrNull;
    if (last != null && last.bold == bold && last.italic == italic) {
      out[out.length - 1] = IreneSpan(
        last.text + piece,
        bold: bold,
        italic: italic,
      );
    } else {
      out.add(IreneSpan(piece, bold: bold, italic: italic));
    }
  }

  // Which markers have a partner later in the line; a lone one is dropped.
  final pairs = _pairedMarkers(text);
  var i = 0;
  while (i < text.length) {
    final ch = text[i];
    if (ch == '`') {
      i++; // code marks: keep the words, lose the ticks
      continue;
    }
    if ((ch == '*' || ch == '_') && i + 1 < text.length && text[i + 1] == ch) {
      if (pairs.contains(i)) {
        push();
        bold = !bold;
      }
      i += 2;
      continue;
    }
    if (ch == '*' || (ch == '_' && _wordEdge(text, i))) {
      if (pairs.contains(i)) {
        push();
        italic = !italic;
        i++;
        continue;
      }
      if (ch == '*' && _looksLikeMark(text, i)) {
        i++;
        continue;
      }
    }
    buf.write(ch);
    i++;
  }
  push();
  return _trimEnds(out);
}

/// Positions of emphasis markers that open or close a pair.
Set<int> _pairedMarkers(String text) {
  final found = <int>{};
  for (final pairOfTwo in [true, false]) {
    for (final ch in ['*', '_']) {
      int? open;
      var i = 0;
      while (i < text.length) {
        final isDouble =
            text[i] == ch && i + 1 < text.length && text[i + 1] == ch;
        final isSingle =
            text[i] == ch &&
            !isDouble &&
            (i == 0 || text[i - 1] != ch) &&
            (ch == '*' || _wordEdge(text, i));
        if ((pairOfTwo && isDouble) || (!pairOfTwo && isSingle)) {
          final width = pairOfTwo ? 2 : 1;
          final after = i + width < text.length ? text[i + width] : ' ';
          final before = i > 0 ? text[i - 1] : ' ';
          if (open == null && after.trim().isNotEmpty) {
            open = i;
          } else if (open != null && before.trim().isNotEmpty) {
            found
              ..add(open)
              ..add(i);
            open = null;
          }
          i += width;
          continue;
        }
        i += isDouble ? 2 : 1;
      }
    }
  }
  return found;
}

/// An underscore only marks emphasis at the edge of a word, so names like
/// "snake_case" keep theirs.
bool _wordEdge(String text, int i) {
  final before = i > 0 ? text[i - 1] : ' ';
  final after = i + 1 < text.length ? text[i + 1] : ' ';
  final letter = RegExp(r'[A-Za-z0-9]');
  return !(letter.hasMatch(before) && letter.hasMatch(after));
}

/// A lone "*" touching a word is a leftover mark ("*Keep going"); one with
/// spaces on both sides ("5 * 3") is kept.
bool _looksLikeMark(String text, int i) {
  final before = i > 0 ? text[i - 1] : ' ';
  final after = i + 1 < text.length ? text[i + 1] : ' ';
  return before.trim().isNotEmpty || after.trim().isNotEmpty;
}

List<IreneSpan> _trimEnds(List<IreneSpan> spans) {
  final out = [...spans];
  while (out.isNotEmpty && out.first.text.trim().isEmpty) {
    out.removeAt(0);
  }
  while (out.isNotEmpty && out.last.text.trim().isEmpty) {
    out.removeLast();
  }
  if (out.isEmpty) return out;
  final first = out.first, last = out.last;
  out[0] = IreneSpan(
    first.text.trimLeft(),
    bold: first.bold,
    italic: first.italic,
  );
  final end = out.length - 1;
  out[end] = IreneSpan(
    out[end].text.trimRight(),
    bold: last.bold,
    italic: last.italic,
  );
  return [
    for (final s in out)
      if (s.text.isNotEmpty) s,
  ];
}

/// The reply as plain text, for copying: no marks, bullets as "•".
String ireneTextPlain(String raw) {
  return ireneBlocks(raw)
      .map(
        (b) => switch (b.kind) {
          IreneBlockKind.bullet => '• ${b.text}',
          IreneBlockKind.numbered => '${b.marker} ${b.text}',
          IreneBlockKind.quote =>
            b.source == null ? b.text : '${b.text}\n— ${b.source}',
          IreneBlockKind.paragraph => b.text,
        },
      )
      .join('\n\n');
}
