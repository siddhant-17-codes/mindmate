import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../controllers/auth_controller.dart';
import '../../utils/error_text.dart';

final Logger _logger = Logger();

/// What the auth screens can ask for. Each call returns null on success or
/// a message safe to show the person.
///
/// After a successful sign-in, AuthController decides where the person goes
/// (verify email, onboarding or home).
abstract interface class AuthActions {
  Future<String?> signIn(String email, String password);

  Future<String?> createAccount(String email, String password);

  /// Returns null on success and also when the person closes the picker.
  Future<String?> signInWithGoogle();

  Future<String?> sendPasswordReset(String email);
}

final authActionsProvider = Provider<AuthActions>(
  (ref) => FirebaseAuthActions(),
);

class FirebaseAuthActions implements AuthActions {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } catch (e) {
      _logger.e('Sign-in failed', error: e);
      return friendlyError(e);
    }
  }

  @override
  Future<String?> createAccount(String email, String password) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) return genericAuthError;
      await user.sendEmailVerification();
      await _createProfileIfMissing(user, email: email.trim());
      return null;
    } catch (e) {
      _logger.e('Account creation failed', error: e);
      return friendlyError(e);
    }
  }

  @override
  Future<String?> signInWithGoogle() async {
    try {
      final account = await AuthController.to.googleSign.signIn();
      if (account == null) return null; // Closed the picker.
      final tokens = await account.authentication;
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(
          accessToken: tokens.accessToken,
          idToken: tokens.idToken,
        ),
      );
      final user = _auth.currentUser;
      if (user == null) return genericAuthError;
      final mail = user.email ?? account.email;
      final shown = user.displayName?.trim() ?? '';
      await _createProfileIfMissing(
        user,
        email: mail,
        name: shown.isEmpty ? mail.split('@').first : shown,
      );
      // The auth event can arrive before the profile exists: route again
      // so a new person lands on onboarding.
      await AuthController.to.routeSignedInUser();
      return null;
    } catch (e) {
      _logger.e('Google sign-in failed', error: e);
      return friendlyError(e);
    }
  }

  @override
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } catch (e) {
      _logger.e('Password reset failed', error: e);
      return friendlyError(e);
    }
  }

  Future<void> _createProfileIfMissing(
    User user, {
    required String email,
    String? name,
  }) async {
    final doc = _db.collection('users').doc(user.uid);
    if ((await doc.get()).exists) return;
    await doc.set({
      'uid': user.uid,
      'email': email,
      if (name != null) 'name': name,
      'timestamp': Timestamp.now(),
    });
  }
}
