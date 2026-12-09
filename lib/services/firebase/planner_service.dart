import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// The task list and today's priority in Firestore:
/// `users/{uid}/planner/tasks`, one small document.
///
/// A write that cannot reach the server within a few seconds is left to
/// Firestore's own offline queue instead of freezing the screen; it is sent
/// when the phone is back online.
class FirestorePlannerStore implements PlannerStore {
  FirestorePlannerStore(String uid, [FirebaseFirestore? db])
    : _doc = (db ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(uid)
          .collection('planner')
          .doc('tasks');

  final DocumentReference<Map<String, dynamic>> _doc;

  static const _wait = Duration(seconds: 6);
  static const _readWait = Duration(seconds: 10);

  @override
  Future<PlannerData?> load() async {
    DocumentSnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await _doc.get().timeout(_readWait);
    } on TimeoutException {
      // A slow connection: use what this phone already has, if anything.
      snapshot = await _doc.get(const GetOptions(source: Source.cache));
    }
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return PlannerData.fromJson(Map<String, Object?>.from(data));
  }

  @override
  Future<void> save(PlannerData data) {
    final clean = data.sanitized();
    return _doc
        .set({
          'items': clean.tasks,
          if (clean.priority != null) 'priority': clean.priority,
        })
        .timeout(_wait, onTimeout: () {});
  }
}
