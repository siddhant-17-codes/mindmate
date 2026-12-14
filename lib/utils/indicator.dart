import 'package:flutter/material.dart';
import 'package:mindmate/app/theme/mm_colors.dart';
import 'package:mindmate/ui/notify.dart';

/// A small "working on it" card over the screen, in the app's own theme.
class Indicator {
  static bool _open = false;

  static void showLoading() {
    if (_open) return;
    _open = true;
    showAppDialog<void>((context) {
      final c = MmColors.of(context);
      return PopScope(
        canPop: false,
        child: Center(
          child: Container(
            key: const Key('loading'),
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: c.line),
            ),
            child: const Center(
              child: SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
            ),
          ),
        ),
      );
    }, barrierDismissible: false).whenComplete(() => _open = false);
  }

  /// Closes the loading card, and only that: a message on screen is left
  /// alone.
  static void closeLoading() {
    if (!_open) return;
    rootNavigatorKey.currentState?.pop();
  }
}
