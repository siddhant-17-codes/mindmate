import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mindmate/services/safety_phrases.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// The journal in Firestore: `users/{uid}/journal/{id}`.
///
/// A write that cannot reach the server within a few seconds is left to
/// Firestore's own offline queue instead of freezing the screen; it is sent
/// when the phone is back online.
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
    await ref.set(_fields(entry)).timeout(_wait, onTimeout: () {});
    return entry;
  }

  @override
  Future<void> update(JournalEntry entry) {
    return _entries
        .doc(entry.id)
        .set(_fields(entry))
        .timeout(_wait, onTimeout: () {});
  }

  @override
  Future<void> restore(JournalEntry entry) => update(entry);

  @override
  Future<void> remove(String id) {
    return _entries.doc(id).delete().timeout(_wait, onTimeout: () {});
  }
}

/// The signed-in person's journal, with the on-device safety phrases attached
/// once they have loaded. Null when nobody is signed in.
JournalBook? journalForCurrentUser() {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null || uid.isEmpty) return null;
  final book = JournalBook(FirestoreJournalStore(uid));
  loadSafetyRules().then((rules) => book.rules = rules);
  return book;
}
