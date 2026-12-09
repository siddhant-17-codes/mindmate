import 'package:firebase_auth/firebase_auth.dart';
//import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
//import 'package:mindmate/screens/onboarding/personal_details.dart';
import 'package:mindmate/utils/error_text.dart';
import 'package:mindmate/utils/indicator.dart';
import 'package:logger/logger.dart';

final Logger _logger = Logger();

class FirebaseAuthentication {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /*Future<void> createAccount(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      _logger.i("User account created successfully: $email");
    } catch (e) {
      _logger.e("Error creating user account: ", error: e);
      Get.snackbar("Error", e.toString());
    }
  }*/

  /// Creates the account and sends the verification email. Returns false
  /// (after telling the person why) if anything failed.
  Future<bool> createAccount(String email, String password) async {
    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      User? user = userCredential.user;

      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
        _logger.i("Verification email sent to: $email");
        Get.snackbar("Verify Email", "Verification link sent to $email");
      }

      _logger.i("User account created successfully: $email");
      return true;
    } catch (e) {
      _logger.e("Error creating user account: ", error: e);
      Get.snackbar("Error", friendlyError(e));
      return false;
    }
  }

  Future<void> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      _logger.i("User logged in: ${_auth.currentUser?.email}");
      Indicator.closeLoading();
      // Navigation happens in AuthController when the auth state changes.
    } catch (e) {
      _logger.e("Login error: ", error: e);
      Indicator.closeLoading();
      Get.snackbar("Something went wrong", friendlyError(e));
    }
  }

  /// Signs out of Firebase and of Google, so the next person on this phone
  /// can choose a different Google account.
  Future<void> logOut() async {
    try {
      try {
        await GoogleSignIn().signOut();
      } catch (e) {
        _logger.w("Google sign-out skipped", error: e);
      }
      await _auth.signOut();
      _logger.i("User logged out");
      // AuthController sends the user to the welcome page.
    } catch (e) {
      _logger.e("Logout error: ", error: e);
      Get.snackbar("Error", friendlyError(e));
    }
  }
}
