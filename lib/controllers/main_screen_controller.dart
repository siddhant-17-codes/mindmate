import 'package:mindmate/app/nav.dart';
import 'package:mindmate/services/lifecycle_handler.dart';
import 'package:mindmate/services/local_data.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mindmate_core/mindmate_core.dart';

class MainScreenController extends GetxController {
  static MainScreenController get to => Get.find();

  late final LifecycleEventHandler _lifecycle;

  @override
  void onInit() {
    super.onInit();
    _lifecycle = LifecycleEventHandler(
      resumeCallBack: () async => refreshContent(),
    );
    WidgetsBinding.instance.addObserver(_lifecycle);
  }

  /// Back from the background: on a new day, ask for today's priority task.
  /// Does nothing unless someone is signed in, so a signed-out person is
  /// never sent into the app.
  void refreshContent() {
    final mine = currentUserLocalData();
    final signedIn = mine != null;
    final lastSeen = mine?.read('prevDate');
    if (signedIn && lastSeen == null) {
      // First visit for this account on this phone: start counting today.
      markVisitedNow();
      return;
    }
    final ask = shouldAskDailyPriority(
      signedIn: signedIn,
      lastSeenIso: lastSeen is String ? lastSeen : null,
      now: DateTime.now(),
    );
    if (ask) {
      Nav.replace('/priority-task');
    }
  }

  final _tabIndex = 0.obs;
  get tabIndex => _tabIndex.value;
  set tabIndex(value) => _tabIndex.value = value;

  @override
  void onReady() {
    super.onReady();
    markVisitedNow();
  }

  void changeTabIndex(int index) {
    tabIndex = index;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(_lifecycle);
    super.onClose();
  }
}
