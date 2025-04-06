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

  static void closeLoading() {
    if (Get.isDialogOpen!) {
      Get.back();
    }
  }
}
