/* import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:logger/logger.dart';
import 'package:mindmate/utils/indicator.dart';

final Logger _logger = Logger();

class FirebaseFunctions {
  final FirebaseFirestore _firebaseFirestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> createUserCredential(String email, {String? name}) async {
    try {
      final snapshot =
          await _firebaseFirestore
              .collection('users')
              .doc(_auth.currentUser!.uid)
              .get();

      if (snapshot.exists) {
        Indicator.closeLoading();
        Get.snackbar(
          'Error',
          'Email address already in use by another account',
        );
      } else {
        await _firebaseFirestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .set({
              "uid": _auth.currentUser!.uid,
              "email": email,
              "timestamp": Timestamp.now(),
            })
            .then((value) {
              Indicator.closeLoading();
              _logger.i("User credential created successfully.");
            });
      }
    } catch (e) {
      _logger.e("Error creating user credential:", error: e);
      Get.snackbar('Something went wrong', e.toString());
    }
  }

  Future<void> createUserCredentialForGoogleSignUp(
    String email,
    String name,
  ) async {
    try {
      final snapshot =
          await _firebaseFirestore
              .collection('users')
              .doc(_auth.currentUser!.uid)
              .get();

      if (snapshot.exists) {
        Indicator.closeLoading();
      } else {
        await _firebaseFirestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .set({
              "uid": _auth.currentUser!.uid,
              "name": name,
              "email": email,
              "timestamp": Timestamp.now(),
            })
            .then((value) {
              Indicator.closeLoading();
              _logger.i("Google Sign-Up user credential created.");
            });
      }
    } catch (e) {
      _logger.e("Error during Google Sign-Up credential creation:", error: e);
      Get.snackbar('Something went wrong', e.toString());
    }
  }

  Future<bool> checkIfUserDetailsExist() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final userDoc =
          await _firebaseFirestore.collection('users').doc(user.uid).get();
      bool exists = userDoc.exists && userDoc.data()!.containsKey('phone');

      if (exists) {
        _logger.i("User details exist in Firestore.");
      } else {
        _logger.w("No user details found in Firestore.");
      }

      return exists;
    } catch (e) {
      _logger.e("Error checking user details:", error: e);
      return false;
    }
  }

  Future<void> storePersonalDetails(
    String name,
    String surname,
    String phone,
    String gender,
    String dob,
  ) async {
    try {
      var snapshot =
          await _firebaseFirestore
              .collection('users')
              .doc(_auth.currentUser!.uid)
              .get();

      if (snapshot.exists && snapshot.data()!.containsKey('phone')) {
        Indicator.closeLoading();
        Get.snackbar('Warning', 'Details already filled');
      } else {
        await _firebaseFirestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .update({
              "name": name,
              "surname": surname,
              "phone": phone,
              "gender": gender,
              "dob": dob,
              "timestamp": Timestamp.now(),
            })
            .then((value) {
              Indicator.closeLoading();
              Get.toNamed('/survey-intro');
              _logger.i("Personal details stored successfully.");
            });
      }
    } catch (e) {
      _logger.e("Error storing personal details:", error: e);
      Get.snackbar('Something went wrong', e.toString());
    }
  }

  Future<void> storeAnonymousName(String username) async {
    try {
      var snapshot =
          await _firebaseFirestore
              .collection('users')
              .doc(_auth.currentUser!.uid)
              .get();

      if (snapshot.exists && snapshot.data()!.containsKey('username')) {
        Indicator.closeLoading();
        Get.snackbar('Warning', 'Details already filled');
      } else {
        await _firebaseFirestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .update({"username": username, "timestamp": Timestamp.now()})
            .then((value) {
              Indicator.closeLoading();
              Get.toNamed('/survey-intro');
              _logger.i("Anonymous name stored successfully.");
            });
      }
    } catch (e) {
      _logger.e("Error storing anonymous name:", error: e);
      Get.snackbar('Something went wrong', e.toString());
    }
  }
}
 */

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:logger/logger.dart';
import 'package:mindmate/utils/error_text.dart';
//import 'package:mindmate/utils/indicator.dart';

final Logger _logger = Logger();

class FirebaseFunctions {
  final FirebaseFirestore _firebaseFirestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> createUserCredential(String email, {String? name}) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception("User is not authenticated.");

      final snapshot =
          await _firebaseFirestore.collection('users').doc(uid).get();

      if (snapshot.exists) {
        //await Indicator.closeLoading();
        Get.snackbar(
          'Error',
          'Email address already in use by another account',
        );
      } else {
        await _firebaseFirestore.collection('users').doc(uid).set({
          "uid": uid,
          "email": email,
          "timestamp": Timestamp.now(),
        });
        //await Indicator.closeLoading();
        _logger.i("User credential created successfully.");
      }
    } catch (e) {
      //await Indicator.closeLoading();
      _logger.e("Error creating user credential:", error: e);
      Get.snackbar('Something went wrong', friendlyError(e));
    }
  }

  Future<void> createUserCredentialForGoogleSignUp(
    String email,
    String name,
  ) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception("User is not authenticated.");

      final snapshot =
          await _firebaseFirestore.collection('users').doc(uid).get();

      if (!snapshot.exists) {
        await _firebaseFirestore.collection('users').doc(uid).set({
          "uid": uid,
          "name": name,
          "email": email,
          "timestamp": Timestamp.now(),
        });
        _logger.i("Google Sign-Up user credential created.");
      }
      //await Indicator.closeLoading();
    } catch (e) {
      //await Indicator.closeLoading();
      _logger.e("Error during Google Sign-Up credential creation:", error: e);
      Get.snackbar('Something went wrong', friendlyError(e));
    }
  }

  /* Future<bool> checkIfUserDetailsExist() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final userDoc =
          await _firebaseFirestore.collection('users').doc(user.uid).get();
      final data = userDoc.data();
      bool exists = userDoc.exists && data != null && data.containsKey('phone');

      exists
          ? _logger.i("User details exist in Firestore.")
          : _logger.w("No user details found in Firestore.");

      return exists;
    } catch (e) {
      _logger.e("Error checking user details:", error: e);
      return false;
    }
  } */

  Future<bool> checkIfUserDetailsExist() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final userDoc =
          await _firebaseFirestore.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        _logger.w("User document does not exist.");
        return false;
      }

      final data = userDoc.data();
      if (data == null || !data.containsKey('phone')) {
        _logger.w("User document exists but 'phone' field is missing.");
        return false;
      }

      _logger.i("User details exist in Firestore.");
      return true;
    } catch (e) {
      _logger.e("Error checking user details:", error: e);
      return false;
    }
  }

  /*   Future<bool> checkIfUserDetailsExist() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        _logger.w("No authenticated user found.");
        return false;
      }

      _logger.i("🧩 Authenticated UID: ${user.uid}");

      final docRef = _firebaseFirestore.collection('users').doc(user.uid);
      _logger.i("📄 Trying to read document path: users/${user.uid}");

      final userDoc = await docRef.get();

      if (!userDoc.exists) {
        _logger.w("❌ User document does not exist at: users/${user.uid}");
        return false;
      }

      final data = userDoc.data();
      if (data == null || !data.containsKey('phone')) {
        _logger.w("⚠️ User document exists but 'phone' field is missing.");
        return false;
      }

      _logger.i("✅ User details exist in Firestore.");
      return true;
    } catch (e, stackTrace) {
      _logger.e(
        "🔥 Error checking user details:",
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  } */

  Future<void> storePersonalDetails(
    String name,
    String surname,
    String phone,
    String gender,
    String dob,
  ) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception("User is not authenticated.");

      final snapshot =
          await _firebaseFirestore.collection('users').doc(uid).get();
      final data = snapshot.data();

      if (snapshot.exists && data != null && data.containsKey('phone')) {
        //await Indicator.closeLoading();
        Get.snackbar('Warning', 'Details already filled');
      } else {
        await _firebaseFirestore.collection('users').doc(uid).set({
          "name": name,
          "surname": surname,
          "phone": phone,
          "gender": gender,
          "dob": dob,
          "timestamp": Timestamp.now(),
        }, SetOptions(merge: true));

        //await Indicator.closeLoading();
        Get.toNamed('/survey-intro');
        _logger.i("Personal details stored successfully.");
      }
    } catch (e) {
      //await Indicator.closeLoading();
      _logger.e("Error storing personal details:", error: e);
      Get.snackbar('Something went wrong', friendlyError(e));
    }
  }

  Future<void> storeAnonymousName(String username) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception("User is not authenticated.");

      final snapshot =
          await _firebaseFirestore.collection('users').doc(uid).get();
      final data = snapshot.data();

      if (snapshot.exists && data != null && data.containsKey('username')) {
        //await Indicator.closeLoading();
        Get.snackbar('Warning', 'Details already filled');
      } else {
        await _firebaseFirestore.collection('users').doc(uid).set({
          "username": username,
          "timestamp": Timestamp.now(),
        }, SetOptions(merge: true));

        //await Indicator.closeLoading();
        Get.toNamed('/survey-intro');
        _logger.i("Anonymous name stored successfully.");
      }
    } catch (e) {
      //await Indicator.closeLoading();
      _logger.e("Error storing anonymous name:", error: e);
      Get.snackbar('Something went wrong', friendlyError(e));
    }
  }
}
