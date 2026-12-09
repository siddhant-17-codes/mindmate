import 'dart:convert';

import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

/// A tiny in-memory database: document path -> fields.
class MemoryStore implements AccountStore {
  MemoryStore(this.docs);

  final Map<String, Map<String, Object?>> docs;

  /// Makes the next deleteDocs call fail, to test that a retry finishes.
  bool failNextDelete = false;

  @override
  Future<Map<String, Object?>?> readDoc(String path) async => docs[path];

  @override
  Future<List<StoredDoc>> listDocs(String collectionPath) async {
    final prefix = '$collectionPath/';
    final result = <StoredDoc>[];
    for (final entry in docs.entries) {
      if (!entry.key.startsWith(prefix)) continue;
      final id = entry.key.substring(prefix.length);
      if (id.contains('/')) continue;
      result.add(StoredDoc(id, entry.value));
    }
    return result;
  }

  @override
  Future<void> deleteDocs(List<String> paths) async {
    if (failNextDelete) {
      failNextDelete = false;
      throw StateError('network dropped');
    }
    paths.forEach(docs.remove);
  }

  /// Paths that still belong to the given user.
  List<String> pathsOf(String uid) =>
      docs.keys.where((p) => p.startsWith('users/$uid')).toList();
}

final testNow = DateTime.utc(2026, 12, 9, 1, 30);

MemoryStore seeded() {
  return MemoryStore({
    'users/alice': {'name': 'Alice', 'phone': '+91 90000 00000'},
    'users/alice/checkins/2026-12-01': {'mood': 4, 'source': 'tap'},
    'users/alice/checkins/2026-12-02': {'mood': 2, 'source': 'voice'},
    'users/alice/screenings/s1': {'instrument': 'PHQ9', 'score': 7},
    'users/alice/journal/j1': {'text': 'A quiet day.'},
    'users/alice/planner/tasks': {'items': [], 'priority': 'Study'},
    'users/alice/safety/plan': {'steps': 'Call a friend'},
    'users/alice/chats/c1': {'title': 'First chat'},
    'users/alice/chats/c1/messages/m1': {'role': 'user', 'text': 'Hi'},
    'users/alice/chats/c1/messages/m2': {'role': 'assistant', 'text': 'Yo'},
    'users/bob': {'name': 'Bob'},
    'users/bob/checkins/2026-12-01': {'mood': 5, 'source': 'tap'},
    'users/bob/chats/c9/messages/m1': {'role': 'user', 'text': 'Secret'},
  });
}

void main() {
  group('AccountExporter', () {
    test('collects the profile, every collection and chat messages', () async {
      final exporter = AccountExporter(seeded());
      final out = await exporter.export('alice', now: testNow);

      expect(out['format'], exportFormat);
      expect(out['exportedAt'], '2026-12-09T01:30:00.000Z');
      expect((out['profile'] as Map)['name'], 'Alice');
      expect(out['checkins'] as List, hasLength(2));
      expect((out['screenings'] as List).single, containsPair('score', 7));
      expect((out['journal'] as List).single, containsPair('id', 'j1'));
      expect((out['planner'] as List).single, containsPair('id', 'tasks'));
      expect((out['safety'] as List).single, containsPair('id', 'plan'));

      final chats = out['chats'] as List;
      expect(chats, hasLength(1));
      final messages = (chats.single as Map)['messages'] as List;
      expect(messages.map((m) => (m as Map)['text']), ['Hi', 'Yo']);
    });

    test('lists things oldest first when they have a createdAt', () async {
      const later = '2026-12-01T11:00:00Z';
      const earlier = '2026-12-01T10:00:00Z';
      final store = MemoryStore({
        'users/a/chats/c': {'title': 'chat'},
        'users/a/chats/c/messages/x': {'text': 'second', 'createdAt': later},
        'users/a/chats/c/messages/y': {'text': 'first', 'createdAt': earlier},
      });
      final out = await AccountExporter(store).export('a', now: testNow);

      final chat = (out['chats'] as List).single as Map;
      final texts = (chat['messages'] as List).map((m) => (m as Map)['text']);
      expect(texts, ['first', 'second']);
    });

    test('never includes another person\'s data', () async {
      final exporter = AccountExporter(seeded());
      final text = encodeExport(await exporter.export('alice', now: testNow));

      expect(text, isNot(contains('Bob')));
      expect(text, isNot(contains('Secret')));
    });

    test('a person with no data gets an empty but valid export', () async {
      final exporter = AccountExporter(MemoryStore({}));
      final out = await exporter.export('nobody', now: testNow);

      expect(out['profile'], isEmpty);
      expect(out['checkins'], isEmpty);
      expect(out['chats'], isEmpty);
    });

    test('encodeExport produces JSON that reads back the same', () async {
      final exporter = AccountExporter(seeded());
      final text = encodeExport(await exporter.export('alice', now: testNow));
      final decoded = jsonDecode(text) as Map<String, Object?>;

      expect(decoded['format'], exportFormat);
      expect(decoded['checkins'] as List, hasLength(2));
    });
  });

  group('AccountEraser', () {
    test('deletes everything under the user and nothing else', () async {
      final store = seeded();
      final deleted = await AccountEraser(store).erase('alice');

      expect(deleted, 10);
      expect(store.pathsOf('alice'), isEmpty);
      expect(store.docs, contains('users/bob'));
      expect(store.docs, contains('users/bob/chats/c9/messages/m1'));
    });

    test('erasing twice is safe', () async {
      final store = seeded();
      await AccountEraser(store).erase('alice');
      await AccountEraser(store).erase('alice');

      expect(store.pathsOf('alice'), isEmpty);
    });

    test('an interrupted erase keeps the profile so a retry works', () async {
      final store = seeded()..failNextDelete = true;

      await expectLater(AccountEraser(store).erase('alice'), throwsStateError);
      expect(store.docs, contains('users/alice'));

      await AccountEraser(store).erase('alice');
      expect(store.pathsOf('alice'), isEmpty);
    });
  });

  test('export file name uses the local date with two-digit parts', () {
    expect(
      exportFileName(DateTime(2026, 3, 7, 23, 59)),
      'mindmate-export-2026-03-07.json',
    );
  });
}
