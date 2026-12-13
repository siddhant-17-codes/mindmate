import 'package:mindmate/app/nav.dart';
import 'dart:developer';

import 'package:mindmate/services/firebase/firebase_functions.dart';
import 'package:mindmate/ui/notify.dart';
import 'package:mindmate/utils/indicator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

final onboardingControllerProvider =
    ChangeNotifierProvider<OnboardingController>((ref) => OnboardingController());

/// The two onboarding forms: personal details, or an anonymous name.
class OnboardingController extends ChangeNotifier {
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFunctions _functions = FirebaseFunctions();

  bool _isChecked = false;
  bool get isChecked => _isChecked;
  set isChecked(bool value) {
    _isChecked = value;
    notifyListeners();
  }

  final TextEditingController dateInput = TextEditingController();
  final TextEditingController name = TextEditingController();
  final TextEditingController surname = TextEditingController();
  final TextEditingController getPhone = TextEditingController();
  final TextEditingController anonymousName = TextEditingController();

  String _phone = '';
  String get phone => _phone;
  set phone(String value) {
    _phone = value;
    notifyListeners();
  }

  bool _genderBool = false;
  bool get genderBool => _genderBool;
  set genderBool(bool value) {
    _genderBool = value;
    notifyListeners();
  }

  void handleCheckbox() {
    isChecked = !isChecked;
  }

  void onSubmitForm() async {
    if (name.text.isNotEmpty &&
        surname.text.isNotEmpty &&
        getPhone.text.isNotEmpty &&
        dateInput.text.isNotEmpty) {
      if (getPhone.text.length < 10) {
        snack("Error", "Phone number should be of 10 digits");
      } else {
        Indicator.showLoading();
        String gender =
            isChecked ? 'Not Specified' : (genderBool ? 'Male' : 'Female');
        String phoneNumber = "$phone ${getPhone.text}";
        await _functions
            .storePersonalDetails(
              name.text,
              surname.text,
              phoneNumber,
              gender,
              dateInput.text,
            )
            .then((value) {
              name.clear();
              surname.clear();
              getPhone.clear();
              dateInput.clear();
              FocusManager.instance.primaryFocus?.unfocus();
            });
      }
    } else {
      snack("Error", "All Fields are required");
    }
  }

  void onSubmitAnonymousName() {
    if (anonymousName.text.isNotEmpty) {
      Indicator.showLoading();
      _functions.storeAnonymousName(anonymousName.text).then((value) {
        anonymousName.clear();
        FocusManager.instance.primaryFocus?.unfocus();
        Indicator.closeLoading();
        Nav.clearTo('/survey'); // Navigate to the Survey Page
      });
    } else {
      snack("Can't continue!", "Please select a name for yourself");
    }
  }

  void handleDatePicker(BuildContext context) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      initialDatePickerMode: DatePickerMode.day,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );

    if (pickedDate != null) {
      String formattedDate = DateFormat.yMMMMd().format(pickedDate);
      dateInput.text = formattedDate;
    } else {
      log("Date is not selected");
    }
  }
}
