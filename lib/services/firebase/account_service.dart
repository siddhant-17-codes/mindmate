import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:mindmate/controllers/auth_controller.dart';
import 'package:mindmate/features/irene/irene_history_store.dart';
import 'package:mindmate/services/firebase/journal_service.dart';
import 'package:mindmate/services/local_data.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// Firestore values turned into plain JSON-friendly values.
Object? _plain(Object? value) {
  if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
  if (value is DateTime) return value.toUtc().toIso8601String();
  if (value is GeoPoint) {
    return {'latitude': value.latitude, 'longitude': value.longitude};
  }
  if (value is DocumentReference) return value.path;
  if (value is Map) {
    return {for (final e in value.entries) '${e.key}': _plain(e.value)};
  }
  if (value is Iterable) return [for (final e in value) _plain(e)];
  return value;
}

Map<String, Object?> _plainMap(Map<String, dynamic> data) => {
  for (final e in data.entries) e.key: _plain(e.value),
};

/// The app's Firestore, as the export/erase engine sees it.
class FirestoreAccountStore implements AccountStore {
  FirestoreAccountStore([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<Map<String, Object?>?> readDoc(String path) async {
    final snapshot = await _db.doc(path).get();
    final data = snapshot.data();
    return data == null ? null : _plainMap(data);
  }

  @override
  Future<List<StoredDoc>> listDocs(String collectionPath) async {
    final query = await _db.collection(collectionPath).get();
    return [
      for (final doc in query.docs) StoredDoc(doc.id, _plainMap(doc.data())),
    ];
  }

  @override
  Future<void> deleteDocs(List<String> paths) async {
    // A Firestore batch holds at most 500 writes.
    for (var i = 0; i < paths.length; i += 400) {
      final end = i + 400 < paths.length ? i + 400 : paths.length;
      final batch = _db.batch();
      for (final path in paths.sublist(i, end)) {
        batch.delete(_db.doc(path));
      }
      await batch.commit();
    }
  }
}

/// Thrown when the person closes the Google sign-in sheet.
class ReauthCancelled implements Exception {
  const ReauthCancelled();
}

/// Download or delete everything MindMate holds about the signed-in person.
class AccountService {
  AccountService({FirebaseAuth? auth, AccountStore? store})
    : _auth = auth ?? FirebaseAuth.instance,
      _store = store ?? FirestoreAccountStore();

  final FirebaseAuth _auth;
  final AccountStore _store;

  User get _user {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    return user;
  }

  bool get usesPassword =>
      _user.providerData.any((p) => p.providerId == 'password');

  /// The whole export as readable JSON text.
  Future<String> exportJson() async {
    final data = await AccountExporter(
      _store,
    ).export(_user.uid, now: DateTime.now());
    return encodeExport(data);
  }

  /// Firebase only deletes an account that signed in a moment ago, so
  /// confirm the person's identity again before touching anything.
  Future<void> confirmIdentity({String? password}) async {
    final user = _user;
    if (usesPassword) {
      final email = user.email;
      if (email == null || password == null || password.isEmpty) {
        throw FirebaseAuthException(code: 'missing-password');
      }
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
      return;
    }
    final google = Get.find<AuthController>().googleSign;
    final account = await google.signIn();
    if (account == null) throw const ReauthCancelled();
    final tokens = await account.authentication;
    await user.reauthenticateWithCredential(
      GoogleAuthProvider.credential(
        accessToken: tokens.accessToken,
        idToken: tokens.idToken,
      ),
    );
  }

  /// Deletes the data, then the account itself. Call [confirmIdentity] first.
  Future<void> deleteAccount() async {
    final user = _user;
    await AccountEraser(_store).erase(user.uid);
    // Tasks and the daily priority live on the phone: remove them too.
    await UserLocalData(DeviceValues(), user.uid).eraseAll();
    // The journal's copy on the phone and any unsaved drafts go too.
    await FileJournalLocal.eraseAll(user.uid);
    // So do Irene's conversations kept on the phone.
    await DeviceIreneHistoryStore.eraseLocal(user.uid);
    resetIreneHistories();
    await user.delete();
    try {
      await Get.find<AuthController>().googleSign.signOut();
    } catch (_) {
      // Already signed out of Google: nothing to do.
    }
  }
}
