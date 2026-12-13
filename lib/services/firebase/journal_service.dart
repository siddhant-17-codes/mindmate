import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindmate/services/safety_phrases.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:path_provider/path_provider.dart';

/// The journal in Firestore: `users/{uid}/journal/{id}`.
///
/// A call that gets no answer within a few seconds throws a
/// timeout error; the phone copy in [SyncedJournalStore] keeps the page
/// and tries again later.
class FirestoreJournalStore implements JournalStore {
  FirestoreJournalStore(String uid, [FirebaseFirestore? db])
    : _entries = (db ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(uid)
          .collection('journal');

  final CollectionReference<Map<String, dynamic>> _entries;

  static const _wait = Duration(seconds: 6);

  Map<String, dynamic> _fields(JournalEntry e) => {
    'text': e.text,
    'day': journalDay(e.createdAt),
    'createdAt': Timestamp.fromDate(e.createdAt),
    if (e.updatedAt != null) 'updatedAt': Timestamp.fromDate(e.updatedAt!),
    'title': e.title,
    'kind': e.kind,
    'font': e.style.font,
    'size': e.style.size,
    'align': e.style.align,
    'paper': e.style.paper,
    'spacing': e.style.spacing,
    'pinned': e.pinned,
  };

  @override
  Future<List<JournalEntry>> load() async {
    final snapshot = await _entries.get();
    final loaded = <JournalEntry>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final text = data['text'];
      if (text is! String) continue;
      final created = data['createdAt'];
      final updated = data['updatedAt'];
      final title = data['title'];
      final kind = data['kind'];
      loaded.add(
        JournalEntry(
          id: doc.id,
          text: text,
          createdAt:
              created is Timestamp
                  ? created.toDate()
                  : DateTime.fromMillisecondsSinceEpoch(0),
          updatedAt: updated is Timestamp ? updated.toDate() : null,
          title: title is String ? title : '',
          kind: kind is String && kind.isNotEmpty ? kind : 'free',
          style: PageStyle.from(
            font: data['font'],
            size: data['size'],
            align: data['align'],
            paper: data['paper'],
            spacing: data['spacing'],
          ),
          pinned: data['pinned'] == true,
        ),
      );
    }
    return loaded;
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
    final ref = _entries.doc();
    final entry = JournalEntry(
      id: ref.id,
      text: text,
      createdAt: createdAt,
      title: title,
      kind: kind,
      style: style,
      pinned: pinned,
    );
    await ref.set(_fields(entry)).timeout(_wait);
    return entry;
  }

  @override
  Future<void> update(JournalEntry entry) {
    return _entries.doc(entry.id).set(_fields(entry)).timeout(_wait);
  }

  @override
  Future<void> restore(JournalEntry entry) => update(entry);

  @override
  Future<void> remove(String id) {
    return _entries.doc(id).delete().timeout(_wait);
  }
}

/// The phone's own copy of one person's journal: a file in the app's
/// private folder, named after the account so two accounts on one phone
/// never share it.
class FileJournalLocal implements JournalLocalCopy {
  FileJournalLocal(String uid) : _name = 'journal_${_safe(uid)}.json';

  final String _name;

  static String _safe(String uid) => uid.replaceAll(RegExp('[^A-Za-z0-9_-]'), '');

  Future<File> _file([String suffix = '']) async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/$_name$suffix');
  }

  @override
  Future<String?> read() async {
    final f = await _file();
    return await f.exists() ? f.readAsString() : null;
  }

  @override
  Future<void> write(String text) async {
    // Written beside the real file first, so a crash never leaves half a page.
    final temp = await _file('.tmp');
    await temp.writeAsString(text, flush: true);
    await temp.rename((await _file()).path);
  }

  /// Removes every file this feature keeps on the phone for [uid]: the
  /// journal copy and the unsaved drafts. Used when the account is deleted.
  static Future<void> eraseAll(String uid) async {
    try {
      final dir = await getApplicationSupportDirectory();
      final id = _safe(uid);
      if (id.isEmpty) return;
      if (_bookUid == uid) {
        _bookUid = null;
        _book = null;
      }
      await for (final f in dir.list()) {
        final name = f.uri.pathSegments.last;
        if (name.startsWith('journal_$id.json') ||
            name.startsWith('write_draft_${id}_')) {
          await f.delete();
        }
      }
    } catch (_) {
      // Nothing left to remove, or the folder is gone.
    }
  }
}

String? _bookUid;
JournalBook? _book;

/// The journal of the account [uid]: kept on this phone first, backed up to
/// the account after. Null when nobody is signed in.
///
/// The same journal is returned for the same account, so every screen sees
/// the same pages; a different account gets a fresh one.
JournalBook? journalForUid(String? uid) {
  if (uid == null || uid.isEmpty) return null;
  if (_bookUid == uid && _book != null) return _book;
  final book = JournalBook(
    SyncedJournalStore(FirestoreJournalStore(uid), FileJournalLocal(uid)),
  );
  loadSafetyRules().then((rules) => book.rules = rules);
  _bookUid = uid;
  return _book = book;
}
