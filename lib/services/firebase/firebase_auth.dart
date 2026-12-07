import 'package:firebase_auth/firebase_auth.dart';
//import 'package:flutter/material.dart';
import 'package:get/get.dart';
//import 'package:mindmate/screens/onboarding/personal_details.dart';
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

  Future<void> createAccount(String email, String password) async {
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
    } catch (e) {
      _logger.e("Error creating user account: ", error: e);
      Get.snackbar("Error", e.toString());
    }
  }

  Future<void> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      _logger.i("User logged in: ${_auth.currentUser?.email}");
      Indicator.closeLoading();
      //Get.offAllNamed('/main-screen', arguments: _auth.currentUser);
      //MaterialPageRoute(builder: (context) => PersonalDetails());
      Get.offAllNamed('/home-page', arguments: _auth.currentUser);
    } catch (e) {
      _logger.e("Login error: ", error: e);
      Indicator.closeLoading();
      Get.snackbar("Something went wrong", e.toString());
    }
  }

  Future<void> logOut() async {
    try {
      await _auth.signOut().then((value) {
        _logger.i("User logged out");
        Get.toNamed("/");
      });
    } catch (e) {
      _logger.e("Logout error: ", error: e);
      Get.snackbar("Error", e.toString());
    }
  }
}
