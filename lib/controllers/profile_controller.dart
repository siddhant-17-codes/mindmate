import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:mindmate/utils/error_text.dart';

class ProfileController extends GetxController {
  static ProfileController get to => Get.find();
  final FirebaseFirestore _firebaseFirestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final _name = ''.obs;
  get name => _name.value;
  set name(value) => _name.value = value;

  final _email = ''.obs;
  get email => _email.value;
  set email(value) => _email.value = value;

  final _username = ''.obs;
  get username => _username.value;
  set username(value) => _username.value = value;

  final _dob = ''.obs;
  get dob => _dob.value;
  set dob(value) => _dob.value = value;

  final _gender = ''.obs;
  get gender => _gender.value;
  set gender(value) => _gender.value = value;

  final _phone = ''.obs;
  get phone => _phone.value;
  set phone(value) => _phone.value = value;

  final _surname = ''.obs;
  get surname => _surname.value;
  set surname(value) => _surname.value = value;

  Future<void> fetchUserDetails() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return; // Not signed in: nothing to read.
    try {
      var snapshot =
          await _firebaseFirestore.collection('users').doc(uid).get();

      if (snapshot.exists) {
        Map<String, dynamic> data = snapshot.data()!;
        name = data['name'] ?? '';
        email = data['email'] ?? '';
        username = data['username'] ?? '';
        dob = data['dob'] ?? '';
        gender = data['gender'] ?? '';
        phone = data['phone'] ?? '';
        surname = data['surname'] ?? '';
      }
      update();
    } catch (e) {
      Get.snackbar('Something went wrong', friendlyError(e));
    }
  }

  /// The profile read for this visit. The page waits on this instead of
  /// starting a new Firestore read every time it rebuilds.
  late final Future<void> loaded;

  @override
  void onInit() {
    super.onInit();
    loaded = fetchUserDetails();
  }
}
