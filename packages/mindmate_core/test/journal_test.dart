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
  Future<JournalEntry> add(String text, DateTime createdAt) async {
    _check();
    final entry = JournalEntry(
      id: 'e${_next++}',
      text: text,
      createdAt: createdAt,
    );
    saved.add(entry);
    return entry;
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
}
