import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class LifecycleEventHandler extends WidgetsBindingObserver {
  final AsyncCallback resumeCallBack;

  LifecycleEventHandler({required this.resumeCallBack});

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    // Only a return to the foreground. Inactive (notification shade, a
    // permission dialog), paused, hidden and detached used to run this
    // callback too, so the app could navigate while in the background.
    if (state == AppLifecycleState.resumed) {
      await resumeCallBack();
    }
  }
}
