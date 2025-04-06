// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:get/get.dart';
// import 'package:logger/logger.dart';
// import 'package:mindmate/utils/indicator.dart';

// final Logger _logger = Logger();

// class FirebaseFunctions {
//   final FirebaseFirestore _firebaseFirestore = FirebaseFirestore.instance;
//   final FirebaseAuth _auth = FirebaseAuth.instance;

//   Future<void> createUserCredential(String email, {String? name}) async {
//     try {
//       final snapshot =
//           await _firebaseFirestore
//               .collection('users')
//               .doc(_auth.currentUser!.uid)
//               .get();

//       if (snapshot.exists) {
//         Indicator.closeLoading();
//         Get.snackbar(
//           'Error',
//           'Email address already in use by another account',
//         );
//       } else {
//         await _firebaseFirestore
//             .collection('users')
//             .doc(_auth.currentUser!.uid)
//             .set({
//               "uid": _auth.currentUser!.uid,
//               "email": email,
//               "timestamp": Timestamp.now(),
//             })
//             .then((value) {
//               Indicator.closeLoading();
//               _logger.i("User credential created successfully.");
//             });
//       }
//     } catch (e) {
//       _logger.e("Error creating user credential:", error: e);
//       Get.snackbar('Something went wrong', e.toString());
//     }
//   }

//   Future<void> createUserCredentialForGoogleSignUp(
//     String email,
//     String name,
//   ) async {
//     try {
//       final snapshot =
//           await _firebaseFirestore
//               .collection('users')
//               .doc(_auth.currentUser!.uid)
//               .get();

//       if (snapshot.exists) {
//         Indicator.closeLoading();
//       } else {
//         await _firebaseFirestore
//             .collection('users')
//             .doc(_auth.currentUser!.uid)
//             .set({
//               "uid": _auth.currentUser!.uid,
//               "name": name,
//               "email": email,
//               "timestamp": Timestamp.now(),
//             })
//             .then((value) {
//               Indicator.closeLoading();
//               _logger.i("Google Sign-Up user credential created.");
//             });
//       }
//     } catch (e) {
//       _logger.e("Error during Google Sign-Up credential creation:", error: e);
//       Get.snackbar('Something went wrong', e.toString());
//     }
//   }

//   Future<bool> checkIfUserDetailsExist() async {
//     try {
//       final user = _auth.currentUser;
//       if (user == null) return false;

//       final userDoc =
//           await _firebaseFirestore.collection('users').doc(user.uid).get();
//       bool exists = userDoc.exists && userDoc.data()!.containsKey('phone');

//       if (exists) {
//         _logger.i("User details exist in Firestore.");
//       } else {
//         _logger.w("No user details found in Firestore.");
//       }

//       return exists;
//     } catch (e) {
//       _logger.e("Error checking user details:", error: e);
//       return false;
//     }
//   }

//   Future<void> storePersonalDetails(
//     String name,
//     String surname,
//     String phone,
//     String gender,
//     String dob,
//   ) async {
//     try {
//       var snapshot =
//           await _firebaseFirestore
//               .collection('users')
//               .doc(_auth.currentUser!.uid)
//               .get();

//       if (snapshot.exists && snapshot.data()!.containsKey('phone')) {
//         Indicator.closeLoading();
//         Get.snackbar('Warning', 'Details already filled');
//       } else {
//         await _firebaseFirestore
//             .collection('users')
//             .doc(_auth.currentUser!.uid)
//             .update({
//               "name": name,
//               "surname": surname,
//               "phone": phone,
//               "gender": gender,
//               "dob": dob,
//               "timestamp": Timestamp.now(),
//             })
//             .then((value) {
//               Indicator.closeLoading();
//               Get.toNamed('/survey-intro');
//               _logger.i("Personal details stored successfully.");
//             });
//       }
//     } catch (e) {
//       _logger.e("Error storing personal details:", error: e);
//       Get.snackbar('Something went wrong', e.toString());
//     }
//   }

//   Future<void> storeAnonymousName(String username) async {
//     try {
//       var snapshot =
//           await _firebaseFirestore
//               .collection('users')
//               .doc(_auth.currentUser!.uid)
//               .get();

//       if (snapshot.exists && snapshot.data()!.containsKey('username')) {
//         Indicator.closeLoading();
//         Get.snackbar('Warning', 'Details already filled');
//       } else {
//         await _firebaseFirestore
//             .collection('users')
//             .doc(_auth.currentUser!.uid)
//             .update({"username": username, "timestamp": Timestamp.now()})
//             .then((value) {
//               Indicator.closeLoading();
//               Get.toNamed('/survey-intro');
//               _logger.i("Anonymous name stored successfully.");
//             });
//       }
//     } catch (e) {
//       _logger.e("Error storing anonymous name:", error: e);
//       Get.snackbar('Something went wrong', e.toString());
//     }
//   }
// }
