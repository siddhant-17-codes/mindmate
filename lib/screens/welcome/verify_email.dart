import 'dart:async';

import 'package:mindmate/constants/constants.dart';
import 'package:mindmate/controllers/auth_controller.dart';
import 'package:mindmate/services/firebase/firebase_auth.dart';
import 'package:mindmate/utils/error_text.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate/utils/rounded_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

class EmailVerify extends StatefulWidget {
  const EmailVerify({super.key});

  @override
  State<EmailVerify> createState() => _EmailVerifyState();
}

class _EmailVerifyState extends State<EmailVerify> {
  bool isEmailVerified = false;
  bool canResendEmail = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();

    isEmailVerified = FirebaseAuth.instance.currentUser?.emailVerified ?? false;

    if (!isEmailVerified) {
      // Sign-up already sent the first email; "Resend email" sends another.
      canResendEmail = true;

      timer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => checkEmailVerified(),
      );
    }
  }

  Future sendVerificationEmail() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return; // Signed out meanwhile.
      await user.sendEmailVerification();

      if (!mounted) return;
      setState(() => canResendEmail = false);
      await Future.delayed(const Duration(seconds: 5));
      // The person may have left this screen during the wait.
      if (!mounted) return;
      setState(() => canResendEmail = true);
    } catch (e) {
      Get.snackbar('Verification Error', friendlyError(e));
    }
  }

  Future checkEmailVerified() async {
    // Runs every 3 s from a timer: the user can sign out or leave the
    // screen while reload() is in flight.
    await FirebaseAuth.instance.currentUser?.reload();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !mounted) return;
    if (user.emailVerified) {
      timer?.cancel();
      try {
        // The server reads this from the sign-in token: refresh it now.
        await user.getIdToken(true);
      } catch (_) {}
      if (!mounted) return;
      setState(() => isEmailVerified = true);
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SizeConfig().init(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Stack(
              children: [
                Image.asset('assets/memphis.png', fit: BoxFit.contain),
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: SizeConfig.safeVertical! * 0.2,
                    ),
                    child: SvgPicture.asset(
                      'assets/elements/ThumbsUp.svg',
                      fit: BoxFit.contain,
                      height: SizeConfig.safeVertical! * 0.25,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.05),
            Text(
              'Check your email',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.black,
                fontFamily: 'JekoBold',
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.02),
            Text(
              emailSubtitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: CustomColors.appLightGrey,
                fontFamily: 'JekoBold',
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.03),
            TextButton.icon(
              onPressed: checkEmailVerified,
              icon: const Icon(Icons.refresh, color: Colors.black),
              label: const Text(
                'Refresh status',
                style: TextStyle(color: Colors.black),
              ),
            ),
            const Spacer(),
            isEmailVerified
                ? RoundedButton(
                  text: 'Continue',
                  bgColor: CustomColors.appGreen,
                  onClicked: () {
                    timer?.cancel();
                    AuthController.to.routeSignedInUser();
                  },
                )
                : canResendEmail
                ? RoundedButton(
                  text: 'Resend email',
                  bgColor: CustomColors.appGreen,
                  onClicked: () => sendVerificationEmail(),
                )
                : RoundedButton(
                  text: 'Resend email',
                  bgColor: Color.fromRGBO(0, 200, 83, 0.25),
                  onClicked: () {
                    Get.snackbar(
                      "Hold on!",
                      "You can resend the email shortly.",
                    );
                  },
                ),
            TextButton(
              onPressed: () {
                timer?.cancel();
                FirebaseAuthentication().logOut();
              },
              child: const Text(
                'Wrong email? Sign out',
                style: TextStyle(color: Colors.black),
              ),
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.03),
          ],
        ),
      ),
    );
  }
}
