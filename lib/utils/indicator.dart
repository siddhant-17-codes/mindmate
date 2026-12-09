import 'package:mindmate/services/custom_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class Indicator {
  static void showLoading() {
    if (!Get.isDialogOpen!) {
      Get.dialog(
        Center(child: CircularProgressIndicator(color: CustomColors.appGreen)),
        barrierDismissible: false,
      );
    }
  }

  /// Closes the loading dialog. It pops the dialog route directly because
  /// `Get.back()` closes an open snackbar first and would leave the spinner
  /// running when an error snackbar is already on screen.
  static void closeLoading() {
    if (Get.isDialogOpen ?? false) {
      final context = Get.overlayContext;
      if (context != null) {
        Navigator.of(context, rootNavigator: true).pop();
      } else {
        Get.back();
      }
    }
  }
}
