import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// Saves a finished screening to users/{uid}/screenings.
///
/// Returns true when the result was saved. A signed-out user or a network
/// failure returns false; the result screen still shows the score.
typedef SaveScreening = Future<bool> Function(ScreeningResult result);

Future<bool> saveScreeningToAccount(ScreeningResult result) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return false;
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('screenings')
        .add({...result.toFirestore(), 'takenAt': FieldValue.serverTimestamp()});
    return true;
  } catch (_) {
    return false;
  }
}
