import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/ui/notify.dart';
import 'package:flutter/material.dart';

class Indicator {
  static bool _open = false;

  static void showLoading() {
    if (_open) return;
    _open = true;
    showAppDialog<void>(
      (_) =>
          Center(child: CircularProgressIndicator(color: CustomColors.appGreen)),
      barrierDismissible: false,
    ).whenComplete(() => _open = false);
  }

  /// Closes the loading dialog, and only that: a message on screen is left
  /// alone.
  static void closeLoading() {
    if (!_open) return;
    rootNavigatorKey.currentState?.pop();
  }
}
