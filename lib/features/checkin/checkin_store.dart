import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../services/safety_phrases.dart';

/// Where check-ins are kept. The app uses Firestore; tests use memory.
abstract interface class CheckinStore {
  /// Check-ins from the last [days] days, oldest first, kept up to date.
  Stream<List<Checkin>> watchRecent({int days = 90});

  /// Saves [checkin] as that day's check-in. [isNew] is false when the day
  /// already had one (an edit).
  Future<void> save(Checkin checkin, {required bool isNew});
}

/// `users/{uid}/checkins/{YYYY-MM-DD}`.
class FirestoreCheckinStore implements CheckinStore {
  FirestoreCheckinStore({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>>? _collection() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid).collection('checkins');
  }

  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) {
    final col = _collection();
    if (col == null) return Stream.value(const []);
    final from = checkinDay(DateTime.now().subtract(Duration(days: days)));
    return col
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: from)
        .snapshots()
        .map((snap) {
          return [
            for (final d in snap.docs) Checkin.fromFields(d.id, d.data()),
          ].whereType<Checkin>().toList()
            ..sort((a, b) => a.day.compareTo(b.day));
        });
  }

  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {
    final col = _collection();
    if (col == null) throw StateError('Not signed in');
    final fields = checkin.toFields();
    final data = <String, Object>{
      ...fields,
      // Clear what was taken away in an edit.
      for (final key in ['energy', 'sleepHours', 'note'])
        if (!fields.containsKey(key)) key: FieldValue.delete(),
      'source': 'tap',
      'updatedAt': FieldValue.serverTimestamp(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
    // Firestore keeps the write on the phone and sends it when online; do
    // not keep the person waiting for the server if the network is slow.
    await col
        .doc(checkin.day)
        .set(data, SetOptions(merge: true))
        .timeout(const Duration(seconds: 8), onTimeout: () {});
  }
}

final checkinStoreProvider = Provider<CheckinStore>(
  (ref) => FirestoreCheckinStore(),
);

/// The person's recent check-ins, oldest first.
final recentCheckinsProvider = StreamProvider<List<Checkin>>(
  (ref) => ref.watch(checkinStoreProvider).watchRecent(),
);

/// The on-device safety phrases, used to check a check-in note.
final safetyRulesProvider = FutureProvider<SafetyRules?>(
  (ref) => loadSafetyRules(),
);
