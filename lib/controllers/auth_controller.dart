import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:logger/logger.dart';
import 'package:mindmate/controllers/sign_up_controller.dart';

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
      Get.offAllNamed('/');
      return;
    }

    final signingUpByEmail =
        Get.isRegistered<SignUpController>() &&
        SignUpController.to.isLoggedInThroughEmail.value;
    if (signingUpByEmail) {
      Get.offAllNamed('/email-verify');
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

  /// Home if the profile is complete, onboarding otherwise.
  /// A profile is complete once onboarding saved either personal details
  /// (phone) or an anonymous name (username).
  Future<void> routeSignedInUser() async {
    final user = auth.currentUser;
    if (user == null) {
      Get.offAllNamed('/');
      return;
    }
    bool complete = false;
    try {
      final doc = await FirebaseFirestore.instance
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
    Get.offAllNamed(complete ? '/home-page' : '/onboarding');
  }
}
