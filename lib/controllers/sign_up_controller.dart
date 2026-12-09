import 'package:mindmate/controllers/auth_controller.dart';
import 'package:mindmate/services/firebase/firebase_auth.dart';
import 'package:mindmate/services/firebase/firebase_functions.dart';
import 'package:mindmate/utils/error_text.dart';
import 'package:mindmate/utils/indicator.dart';
import 'package:email_validator/email_validator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

class SignUpController extends GetxController {
  static SignUpController get to => Get.find();
  final FirebaseAuthentication _authentication = FirebaseAuthentication();
  final FirebaseFunctions _functions = FirebaseFunctions();
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController confirmPass = TextEditingController();

  AuthController authController = Get.find<AuthController>();

  var isLoggedInThroughEmail = false.obs;

  void onCreateAccount() async {
    if (email.text.isNotEmpty &&
        password.text.isNotEmpty &&
        confirmPass.text.isNotEmpty) {
      if (!EmailValidator.validate(email.text)) {
        Get.snackbar("Error", "Enter a valid email");
      } else if (password.text.length < 8) {
        Get.snackbar("Error", "Enter minimum 8 characters for password");
      } else if (password.text != confirmPass.text) {
        Get.snackbar("Error", "Password & Confirm Password are different");
      } else {
        Indicator.showLoading();
        isLoggedInThroughEmail.value = true;
        final created = await _authentication.createAccount(
          email.text,
          password.text,
        );
        if (!created) {
          // Failed (for example: email already used). Stay on this screen.
          Indicator.closeLoading();
          isLoggedInThroughEmail.value = false;
          return;
        }
        await _functions.createUserCredential(email.text);
        email.clear();
        password.clear();
        confirmPass.clear();
        FocusManager.instance.primaryFocus?.unfocus();
      }
    } else {
      Get.snackbar("Error", "All Fields are required");
    }
  }

  void signUpWithGoogle() async {
    Indicator.showLoading();
    try {
      GoogleSignInAccount? googleSignInAccount =
          await authController.googleSign.signIn();
      if (googleSignInAccount == null) return; // The person backed out.
      GoogleSignInAuthentication googleSignInAuthentication =
          await googleSignInAccount.authentication;
      OAuthCredential oAuthCredential = GoogleAuthProvider.credential(
        accessToken: googleSignInAuthentication.accessToken,
        idToken: googleSignInAuthentication.idToken,
      );
      await authController.auth.signInWithCredential(oAuthCredential);
      final user = authController.auth.currentUser;
      final mail = user?.email ?? googleSignInAccount.email;
      final shown = user?.displayName;
      final name = (shown == null || shown.trim().isEmpty) ? null : shown;
      await _functions.createUserCredentialForGoogleSignUp(
        mail,
        name ?? mail.split('@').first,
      );
      // Profile now exists; route again so a new user lands on onboarding.
      await authController.routeSignedInUser();
    } catch (e) {
      Get.snackbar("Couldn't sign in with Google", friendlyError(e));
    } finally {
      Indicator.closeLoading();
    }
  }

  void signOutWithGoogle() async {
    await _authentication.logOut();
  }
}
