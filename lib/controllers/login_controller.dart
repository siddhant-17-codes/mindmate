import 'package:mindmate/app/nav.dart';
import 'package:mindmate/screens/main/home_page.dart';
import 'package:mindmate/services/firebase/firebase_auth.dart';
import 'package:mindmate/utils/error_text.dart';
import 'package:mindmate/utils/indicator.dart';
import 'package:email_validator/email_validator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LoginController extends GetxController {
  static LoginController get to => Get.find();
  final FirebaseAuthentication _authentication = FirebaseAuthentication();

  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController mailForResetPass = TextEditingController();

  void onLogin() async {
    if (email.text.isNotEmpty && password.text.isNotEmpty) {
      if (!EmailValidator.validate(email.text)) {
        Get.snackbar("Error", "Enter a valid email");
      } else {
        Indicator.showLoading();
        await _authentication.login(email.text, password.text).then((_) {
          email.clear();
          password.clear();
          FocusManager.instance.primaryFocus?.unfocus();
          MaterialPageRoute(builder: (context) => HomePage());
        });
      }
    } else {
      Get.snackbar("Error", "All fields are required");
    }
  }

  void resetPassword() async {
    if (mailForResetPass.text.isNotEmpty &&
        EmailValidator.validate(mailForResetPass.text)) {
      Indicator.showLoading();
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(
          email: mailForResetPass.text.trim(),
        );
        Indicator.closeLoading();
        Nav.replace("/reset-password");
      } catch (e) {
        Indicator.closeLoading();
        Get.snackbar("Error", friendlyError(e));
      }
    } else {
      Get.snackbar("Error", "Enter a valid email");
    }
  }
}
