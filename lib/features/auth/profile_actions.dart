import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:mindmate/utils/error_text.dart';

final Logger _logger = Logger();

/// What the first-run screen needs from the account. A seam, so the screen
/// can be tested without Firebase.
abstract interface class ProfileActions {
  /// A name to start the field with (the Google name, if there is one).
  Future<String?> suggestedName();

  /// Keeps what the person chose to be called. Returns an error message to
  /// show, or null when it worked.
  Future<String?> saveName(String name);
}

final profileActionsProvider = Provider<ProfileActions>(
  (ref) => FirebaseProfileActions(),
);

class FirebaseProfileActions implements ProfileActions {
  @override
  Future<String?> suggestedName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      final doc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
      final saved = doc.data()?['name'];
      if (saved is String && saved.trim().isNotEmpty) return saved.trim();
    } catch (_) {
      // Offline: fall back to what the sign-in gave us.
    }
    final shown = user.displayName?.trim();
    return shown == null || shown.isEmpty ? null : shown;
  }

  @override
  Future<String?> saveName(String name) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'You are signed out. Sign in again.';
    try {
      // `username` marks the profile as set up (see AuthController), and
      // `name` is what Today greets the person with.
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': name,
        'username': name,
        'timestamp': Timestamp.now(),
      }, SetOptions(merge: true));
      return null;
    } catch (e) {
      _logger.e('Saving the name failed', error: e);
      return friendlyError(e);
    }
  }
}
