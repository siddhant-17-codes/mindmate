import 'dart:async';

import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

class _Online implements JournalStore {
  final pages = <String, JournalEntry>{};
  Object? failWith;

  void _check() {
    final problem = failWith;
    if (problem != null) throw problem;
  }

  @override
  Future<List<JournalEntry>> load() async {
    _check();
    return [...pages.values];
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
    final e = JournalEntry(
      id: 'x${pages.length}',
      text: text,
      createdAt: createdAt,
    );
    pages[e.id] = e;
    return e;
  }

  @override
  Future<void> update(JournalEntry entry) async {
    _check();
    pages[entry.id] = entry;
  }

  @override
  Future<void> restore(JournalEntry entry) => update(entry);

  @override
  Future<void> remove(String id) async {
    _check();
    pages.remove(id);
  }
}

class _Phone implements JournalLocalCopy {
  String? text;
  bool full = false;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String value) async {
    if (full) throw StateError('disk full');
    text = value;
  }
}

final _t = DateTime.utc(2026, 12, 13, 9);

SyncedJournalStore _store(_Online online, _Phone phone) {
  var n = 0;
  return SyncedJournalStore(online, phone, newId: () => 'id${n++}');
}

void main() {
  test('a page saved while the server refuses is kept on the phone', () async {
    final online = _Online()..failWith = StateError('permission-denied');
    final phone = _Phone();
    final book = JournalBook(_store(online, phone));
    await book.open();

    final result = await book.save(
      'Dear me',
      kind: 'letter',
      title: 'To me',
      style: const PageStyle(font: 'hand', paper: 'moon'),
    );

    expect(result.status, JournalSaveStatus.saved);
    expect(book.entries.single.kind, 'letter');
    expect(book.unsynced, 1);
    expect(book.syncProblem, isNotNull);
    expect(online.pages, isEmpty);
  });

  test('the phone copy survives a restart with kind, title and look', () async {
    final online = _Online()..failWith = StateError('offline');
    final phone = _Phone();
    final first = JournalBook(_store(online, phone));
    await first.open();
    await first.save(
      'Dear me',
      kind: 'letter',
      title: 'To me',
      style: const PageStyle(font: 'hand', paper: 'moon', size: 3),
    );

    final second = JournalBook(_store(online, phone));
    await second.open();

    final e = second.entries.single;
    expect(e.text, 'Dear me');
    expect(e.kind, 'letter');
    expect(e.title, 'To me');
    expect(e.style.font, 'hand');
    expect(e.style.paper, 'moon');
    expect(e.style.size, 3);
    expect(second.unsynced, 1);
  });

  test('waiting pages are sent when the server answers again', () async {
    final online = _Online()..failWith = StateError('offline');
    final phone = _Phone();
    final book = JournalBook(_store(online, phone));
    await book.open();
    await book.save('one', kind: 'poem');
    await book.save('two');
    expect(book.unsynced, 2);

    online.failWith = null;
    await book.open();

    expect(book.unsynced, 0);
    expect(book.syncProblem, isNull);
    expect(online.pages.length, 2);
    expect(book.entries.length, 2);
    expect(online.pages.values.any((e) => e.kind == 'poem'), isTrue);
  });

  test('a page saved while online is backed up at once', () async {
    final online = _Online();
    final book = JournalBook(_store(online, _Phone()));
    await book.open();

    await book.save('hello');

    expect(book.unsynced, 0);
    expect(online.pages.length, 1);
  });

  test('a delete made offline is sent later and the page stays gone', () async {
    final online = _Online();
    final phone = _Phone();
    final book = JournalBook(_store(online, phone));
    await book.open();
    final saved = await book.save('bye');
    final id = saved.entry!.id;
    expect(online.pages, contains(id));

    online.failWith = StateError('offline');
    expect(await book.delete(id), isTrue);
    expect(book.unsynced, 1);

    online.failWith = null;
    await book.open();

    expect(online.pages, isEmpty);
    expect(book.entries, isEmpty);
    expect(book.unsynced, 0);
  });

  test('an edit made offline wins over the older online copy', () async {
    final online = _Online();
    final book = JournalBook(_store(online, _Phone()));
    await book.open();
    final saved = await book.save('first words');
    final id = saved.entry!.id;

    online.failWith = StateError('offline');
    await book.update(id, text: 'second words', title: 'New title');
    online.failWith = null;
    await book.open();

    expect(book.entries.single.text, 'second words');
    expect(online.pages[id]!.text, 'second words');
    expect(online.pages[id]!.title, 'New title');
  });

  test('pages that were deleted elsewhere drop out after a refresh', () async {
    final online = _Online();
    final book = JournalBook(_store(online, _Phone()));
    await book.open();
    final saved = await book.save('shared');
    online.pages.remove(saved.entry!.id);

    await book.open();

    expect(book.entries, isEmpty);
  });

  test('pages from other devices appear', () async {
    final online = _Online();
    online.pages['far'] = JournalEntry(
      id: 'far',
      text: 'from my tablet',
      createdAt: _t,
    );
    final book = JournalBook(_store(online, _Phone()));

    await book.open();

    expect(book.entries.single.text, 'from my tablet');
  });

  test('a phone that cannot write says the page was not saved', () async {
    final phone = _Phone()..full = true;
    final book = JournalBook(_store(_Online(), phone));
    await book.open();

    final result = await book.save('hello');

    expect(result.status, JournalSaveStatus.failed);
    expect(result.error, isA<StateError>());
    expect(book.entries, isEmpty);
  });

  test('entries round-trip through the phone copy format', () {
    final e = JournalEntry(
      id: 'a',
      text: 'words',
      createdAt: _t,
      updatedAt: _t.add(const Duration(hours: 1)),
      title: 'T',
      kind: 'gratitude',
      style: const PageStyle(
        font: 'type',
        size: 0,
        align: 'center',
        paper: 'day',
        spacing: 2,
      ),
      pinned: true,
    );

    final back = journalEntryFromJson(journalEntryToJson(e))!;

    expect(back.id, 'a');
    expect(back.createdAt, _t);
    expect(back.updatedAt, _t.add(const Duration(hours: 1)));
    expect(back.kind, 'gratitude');
    expect(back.style, e.style);
    expect(back.pinned, isTrue);
    expect(journalEntryFromJson({'id': 'a'}), isNull);
    expect(journalEntryFromJson('nope'), isNull);
  });

  test('an unreadable phone copy starts empty instead of crashing', () async {
    final phone = _Phone()..text = '{not json';
    final book = JournalBook(_store(_Online(), phone));

    await book.open();

    expect(book.entries, isEmpty);
    await book.save('still works');
    expect(book.entries.length, 1);
  });

  test('pages on the phone show before the online copy answers', () async {
    final phone = _Phone();
    final offline = _Online()..failWith = StateError('offline');
    final first = JournalBook(_store(offline, phone));
    await first.open();
    await first.save('already here');

    final slow = _Slow();
    final book = JournalBook(
      SyncedJournalStore(slow, phone, loadWait: const Duration(seconds: 30)),
    );
    var early = 0;
    final done = book.open(onEarly: () => early = book.entries.length);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(early, 1);
    expect(book.entries.single.text, 'already here');

    slow.release.complete();
    await done;
    expect(book.entries.length, 1);
  });
}

class _Slow extends _Online {
  final release = Completer<void>();

  @override
  Future<List<JournalEntry>> load() async {
    await release.future;
    return super.load();
  }
}
