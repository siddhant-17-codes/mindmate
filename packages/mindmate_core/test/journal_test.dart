import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

class _MemoryStore implements JournalStore {
  final saved = <JournalEntry>[];
  bool failing = false;
  int _next = 1;

  void _check() {
    if (failing) {
      throw StateError('offline');
    }
  }

  @override
  Future<List<JournalEntry>> load() async {
    _check();
    return [...saved];
  }

  @override
  Future<JournalEntry> add(
    String text,
    DateTime createdAt, {
    String title = '',
    String kind = 'free',
    PageStyle style = const PageStyle(),
    bool pinned = false,
  }) async {
    _check();
    final entry = JournalEntry(
      id: 'e${_next++}',
      text: text,
      createdAt: createdAt,
      title: title,
      kind: kind,
      style: style,
      pinned: pinned,
    );
    saved.add(entry);
    return entry;
  }

  @override
  Future<void> update(JournalEntry entry) async {
    _check();
    final i = saved.indexWhere((e) => e.id == entry.id);
    if (i >= 0) saved[i] = entry;
  }

  @override
  Future<void> restore(JournalEntry entry) async {
    _check();
    saved.add(entry);
  }

  @override
  Future<void> remove(String id) async {
    _check();
    saved.removeWhere((e) => e.id == id);
  }
}

SafetyRules _rules() {
  return SafetyRules(
    crisis: ['want to die'],
    elevated: [],
    negated: [],
    idioms: [],
  );
}

void main() {
  late _MemoryStore store;
  late JournalBook book;
  var minute = 0;

  setUp(() {
    store = _MemoryStore();
    minute = 0;
    book = JournalBook(
      store,
      rules: _rules(),
      clock: () => DateTime(2026, 12, 9, 10, minute++),
    );
  });

  test('saves trimmed text and returns the entry', () async {
    final result = await book.save('  a good day  ');

    expect(result.status, JournalSaveStatus.saved);
    expect(result.entry!.text, 'a good day');
    expect(store.saved.single.text, 'a good day');
  });

  test('empty and whitespace-only text is not saved', () async {
    final result = await book.save('   \n ');

    expect(result.status, JournalSaveStatus.empty);
    expect(store.saved, isEmpty);
  });

  test('text over the limit is refused, at the limit is saved', () async {
    final tooLong = await book.save('a' * (journalMaxChars + 1));
    final atLimit = await book.save('a' * journalMaxChars);

    expect(tooLong.status, JournalSaveStatus.tooLong);
    expect(atLimit.status, JournalSaveStatus.saved);
    expect(store.saved, hasLength(1));
  });

  test('entries are newest first, also after reopening', () async {
    await book.save('first');
    await book.save('second');
    await book.save('third');
    expect(book.entries.map((e) => e.text), ['third', 'second', 'first']);

    final again = JournalBook(store);
    await again.open();
    expect(again.entries.map((e) => e.text), ['third', 'second', 'first']);
  });

  test('a crisis phrase is reported, and the entry is still saved', () async {
    final result = await book.save('Some days I just want to die');

    expect(result.risk, RiskLevel.crisis);
    expect(result.status, JournalSaveStatus.saved);
  });

  test('a crisis is reported even when saving fails', () async {
    store.failing = true;

    final result = await book.save('I want to die');

    expect(result.status, JournalSaveStatus.failed);
    expect(result.risk, RiskLevel.crisis);
    expect(book.entries, isEmpty);
  });

  test('ordinary text has no risk', () async {
    final result = await book.save('Walked to the park');

    expect(result.risk, RiskLevel.none);
  });

  test('without safety phrases loaded, saving still works', () async {
    book.rules = null;

    final result = await book.save('I want to die');

    expect(result.status, JournalSaveStatus.saved);
    expect(result.risk, RiskLevel.none);
  });

  test('delete removes the entry, undo puts it back in place', () async {
    await book.save('first');
    final middle = (await book.save('second')).entry!;
    await book.save('third');

    expect(await book.delete(middle.id), isTrue);
    expect(book.entries.map((e) => e.text), ['third', 'first']);

    expect(await book.undoDelete(), isTrue);
    expect(book.entries.map((e) => e.text), ['third', 'second', 'first']);
    expect(store.saved.map((e) => e.id), contains(middle.id));
  });

  test('undo with nothing deleted does nothing', () async {
    expect(await book.undoDelete(), isFalse);
  });

  test('a refused delete leaves the list as it was', () async {
    final entry = (await book.save('keep me')).entry!;
    store.failing = true;

    expect(await book.delete(entry.id), isFalse);
    expect(book.entries.single.text, 'keep me');
  });

  test('deleting an unknown entry changes nothing', () async {
    await book.save('keep me');

    expect(await book.delete('nope'), isFalse);
    expect(book.entries, hasLength(1));
  });

  test('journalDay uses the local date with two-digit parts', () {
    expect(journalDay(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
  });

  group('pages', () {
    test('keeps the purpose, title and look of a new page', () async {
      const style = PageStyle(font: 'poem', align: 'center', spacing: 2);
      final result = await book.save(
        'one line\nanother',
        title: '  For Maa  ',
        kind: 'poem',
        style: style,
      );

      final e = result.entry!;
      expect(e.title, 'For Maa');
      expect(e.kind, 'poem');
      expect(e.style, style);
      expect(store.saved.single.kind, 'poem');
    });

    test('a long title is cut to the limit', () async {
      final result = await book.save('x', title: 'a' * 500);

      expect(result.entry!.title, hasLength(journalMaxTitle));
    });

    test('editing changes the words and marks the time', () async {
      final e = (await book.save('first draft')).entry!;

      final result = await book.update(e.id, text: ' second draft ');

      expect(result.status, JournalSaveStatus.saved);
      expect(book.entries.single.text, 'second draft');
      expect(book.entries.single.createdAt, e.createdAt);
      expect(book.entries.single.updatedAt, isNotNull);
      expect(store.saved.single.text, 'second draft');
    });

    test('editing checks the new words for risk, and refuses empty', () async {
      final e = (await book.save('fine')).entry!;

      final risky = await book.update(e.id, text: 'I want to die');
      final empty = await book.update(e.id, text: '  ');
      final tooLong = await book.update(
        e.id,
        text: 'a' * (journalMaxChars + 1),
      );

      expect(risky.risk, RiskLevel.crisis);
      expect(empty.status, JournalSaveStatus.empty);
      expect(tooLong.status, JournalSaveStatus.tooLong);
      expect(book.entries.single.text, 'I want to die');
    });

    test('a failed edit leaves the page as it was', () async {
      final e = (await book.save('keep me')).entry!;
      store.failing = true;

      final result = await book.update(e.id, text: 'lost');

      expect(result.status, JournalSaveStatus.failed);
      expect(book.entries.single.text, 'keep me');
    });

    test('the look can change without touching the words', () async {
      final e = (await book.save('words')).entry!;

      await book.update(e.id, style: const PageStyle(paper: 'parchment'));

      expect(book.entries.single.text, 'words');
      expect(book.entries.single.style.paper, 'parchment');
    });

    test('pinned pages come first, then newest first', () async {
      final a = (await book.save('a')).entry!;
      await book.save('b');
      await book.save('c');

      expect(await book.setPinned(a.id, true), isTrue);

      expect(book.find().map((e) => e.text), ['a', 'c', 'b']);
      expect(await book.setPinned('nope', true), isFalse);
    });

    test('find matches words and titles, and filters by purpose', () async {
      await book.save('Walked by the river', kind: 'free');
      await book.save('Dear Maa', title: 'River song', kind: 'poem');
      await book.save('Exam worries', kind: 'reframe');

      expect(book.find(query: 'river'), hasLength(2));
      expect(book.find(query: 'RIVER', kind: 'poem'), hasLength(1));
      expect(book.find(kind: 'reframe').single.text, 'Exam worries');
      expect(book.find(query: 'zzz'), isEmpty);
    });

    test('a page without a title is known by its first line', () {
      final e = JournalEntry(
        id: 'a',
        text: '\n  First line here\nsecond',
        createdAt: DateTime(2026),
      );
      expect(entryTitle(e), 'First line here');
      expect(entryTitle(e.copyWith(title: 'Mine')), 'Mine');
      expect(
        entryTitle(JournalEntry(id: 'b', text: ' ', createdAt: DateTime(2026))),
        'Untitled',
      );
    });
  });

  group('page style', () {
    test('unknown stored values fall back to the default look', () {
      final s = PageStyle.from(
        font: 'comic',
        size: 9,
        align: 'right',
        paper: 'neon',
        spacing: -1,
      );

      expect(s, const PageStyle());
    });

    test('known values are kept', () {
      final s = PageStyle.from(
        font: 'hand',
        size: 3,
        align: 'center',
        paper: 'day',
        spacing: 2,
      );

      expect(s.font, 'hand');
      expect(s.size, 3);
      expect(s.align, 'center');
      expect(s.paper, 'day');
      expect(s.spacing, 2);
    });

    test('copyWith changes one thing and keeps the rest', () {
      final s = const PageStyle(font: 'hand').copyWith(paper: 'moon');

      expect(s.font, 'hand');
      expect(s.paper, 'moon');
    });
  });
}
