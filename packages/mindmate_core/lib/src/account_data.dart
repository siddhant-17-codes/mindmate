/// Export and erase everything MindMate stores about one person.
///
/// The engine knows the data layout (everything lives under `users/{uid}`)
/// but not the database: the app plugs in Firestore, tests plug in memory.
library;

import 'dart:convert';

/// One stored document: its id and its fields.
class StoredDoc {
  const StoredDoc(this.id, this.data);

  final String id;
  final Map<String, Object?> data;
}

/// What the engine needs from a database.
abstract interface class AccountStore {
  /// The fields of one document, or null if it does not exist.
  Future<Map<String, Object?>?> readDoc(String path);

  /// Every document directly inside a collection.
  Future<List<StoredDoc>> listDocs(String collectionPath);

  /// Deletes documents. Missing documents are not an error.
  Future<void> deleteDocs(List<String> paths);
}

/// Format marker written into every export, so future versions can read it.
const exportFormat = 'mindmate-export-v1';

/// Collections directly under `users/{uid}` (chats are handled separately
/// because each chat has a messages subcollection).
const accountCollections = <String>[
  'checkins',
  'screenings',
  'signals',
  'circle',
  'steps',
  'sessions',
  'journal',
  'planner',
  'safety',
];

/// Oldest first by `createdAt` when the documents have it, otherwise by id,
/// so exports read in the order things happened.
List<StoredDoc> _ordered(List<StoredDoc> docs) {
  final sorted = [...docs];
  sorted.sort((a, b) {
    final aTime = '${a.data['createdAt'] ?? ''}';
    final bTime = '${b.data['createdAt'] ?? ''}';
    final byTime = aTime.compareTo(bTime);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  });
  return sorted;
}

/// Builds a complete copy of one person's data.
class AccountExporter {
  const AccountExporter(this.store);

  final AccountStore store;

  Future<Map<String, Object?>> export(
    String uid, {
    required DateTime now,
  }) async {
    final base = 'users/$uid';
    final result = <String, Object?>{
      'format': exportFormat,
      'exportedAt': now.toUtc().toIso8601String(),
      'profile': await store.readDoc(base) ?? <String, Object?>{},
    };
    for (final name in accountCollections) {
      final docs = _ordered(await store.listDocs('$base/$name'));
      result[name] = [
        for (final doc in docs) {'id': doc.id, ...doc.data},
      ];
    }
    final chats = <Map<String, Object?>>[];
    for (final chat in _ordered(await store.listDocs('$base/chats'))) {
      final path = '$base/chats/${chat.id}/messages';
      final messages = _ordered(await store.listDocs(path));
      chats.add({
        'id': chat.id,
        ...chat.data,
        'messages': [
          for (final message in messages) {'id': message.id, ...message.data},
        ],
      });
    }
    result['chats'] = chats;
    return result;
  }
}

/// File name for an export made at [now], in the person's own date, for
/// example `mindmate-export-2026-12-09.json`.
String exportFileName(DateTime now) {
  final local = now.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  final date = '${local.year}-${two(local.month)}-${two(local.day)}';
  return 'mindmate-export-$date.json';
}

/// The export as readable JSON text.
String encodeExport(Map<String, Object?> export) =>
    const JsonEncoder.withIndent('  ').convert(export);

/// Deletes everything under `users/{uid}`.
///
/// Children go first and the profile document goes last, so an interrupted
/// run can simply be started again: the profile still exists until the end.
class AccountEraser {
  const AccountEraser(this.store);

  final AccountStore store;

  /// Returns how many documents were deleted.
  Future<int> erase(String uid) async {
    final base = 'users/$uid';
    var deleted = 0;

    final messagePaths = <String>[];
    final chatPaths = <String>[];
    for (final chat in await store.listDocs('$base/chats')) {
      final chatPath = '$base/chats/${chat.id}';
      chatPaths.add(chatPath);
      for (final message in await store.listDocs('$chatPath/messages')) {
        messagePaths.add('$chatPath/messages/${message.id}');
      }
    }
    deleted += await _delete(messagePaths);
    deleted += await _delete(chatPaths);

    for (final name in accountCollections) {
      final docs = await store.listDocs('$base/$name');
      deleted += await _delete([
        for (final doc in docs) '$base/$name/${doc.id}',
      ]);
    }

    deleted += await _delete([base]);
    return deleted;
  }

  Future<int> _delete(List<String> paths) async {
    if (paths.isEmpty) return 0;
    await store.deleteDocs(paths);
    return paths.length;
  }
}
