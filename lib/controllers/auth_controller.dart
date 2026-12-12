import 'package:mindmate/app/nav.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:logger/logger.dart';
import 'package:mindmate/controllers/sign_up_controller.dart';
import 'package:mindmate/services/local_data.dart';
import 'package:mindmate_core/mindmate_core.dart';

final Logger _logger = Logger();

/// Single owner of "where does the user go after auth changes".
///
/// Firebase restores the signed-in user on its own after the app is killed;
/// [authStateChanges] emits that user (or null) once at startup and again on
/// every sign-in or sign-out. Every route decision is made here, once per
/// change, so screens never race each other with their own navigation.
class AuthController extends GetxController {
  static AuthController get to => Get.find();

  final FirebaseAuth auth = FirebaseAuth.instance;
  final GoogleSignIn googleSign = GoogleSignIn();
  final isSignIn = false.obs;

  StreamSubscription<User?>? _sub;
  String? _routedUid;
  bool _routedOnce = false;

  @override
  void onInit() {
    super.onInit();
    _sub = auth.authStateChanges().listen(_onAuthChanged);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  Future<void> _onAuthChanged(User? user) async {
    isSignIn.value = user != null;
    await _navigatorReady();

    // Ignore repeat events for the same state (token refresh, hot restart).
    if (_routedOnce && user?.uid == _routedUid) return;
    _routedOnce = true;
    _routedUid = user?.uid;

    if (user == null) {
      if (Get.isRegistered<SignUpController>()) {
        SignUpController.to.isLoggedInThroughEmail.value = false;
      }
      Nav.clearTo('/');
      return;
    }

    await routeSignedInUser();
  }

  /// The first auth event can arrive before GetMaterialApp has built its
  /// navigator; wait for it (at most ~2 s) instead of navigating into nothing.
  Future<void> _navigatorReady() async {
    for (var i = 0; i < 120 && Get.key.currentState == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  /// True while [user] signs in with a password and has not verified the
  /// email yet.
  static bool unverified(User user) {
    return needsEmailVerification(
      providerIds: user.providerData.map((p) => p.providerId),
      emailVerified: user.emailVerified,
    );
  }

  /// Verify screen if the email is unconfirmed, onboarding if the profile is
  /// incomplete, Home otherwise. A profile is complete once onboarding saved
  /// either personal details (phone) or an anonymous name (username).
  Future<void> routeSignedInUser() async {
    final current = auth.currentUser;
    if (current == null) {
      Nav.clearTo('/');
      return;
    }
    User user = current;
    if (unverified(user)) {
      // The link may have been clicked on another device: ask once.
      try {
        await user.reload();
        user = auth.currentUser ?? user;
      } catch (e) {
        _logger.w('Could not refresh the email status', error: e);
      }
    }
    final pending = unverified(user);
    var complete = false;
    if (!pending) {
      try {
        final doc =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get();
        final data = doc.data();
        complete =
            data != null &&
            (data.containsKey('phone') || data.containsKey('username'));
      } catch (e) {
        // Offline or a transient error: let the user in rather than
        // bouncing them to onboarding; screens load their own data later.
        _logger.w('Profile check failed, continuing to home', error: e);
        complete = true;
      }
    }
    final landing = landingFor(
      emailVerificationPending: pending,
      profileComplete: complete,
    );
    if (landing == Landing.home) await markVisitedNow();
    Nav.clearTo(switch (landing) {
      Landing.verifyEmail => '/email-verify',
      Landing.onboarding => '/onboarding',
      Landing.home => '/home-page',
    });
  }
}
