import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:mindmate/models/task_model.dart';
import 'package:mindmate/services/local_data.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// The signed-in person's task list.
///
/// This controller lives for the whole app run, so it follows the signed-in
/// account: when the account changes the list is emptied and the new
/// account's own tasks are loaded. Tasks are saved under that account only.
class TaskListController extends GetxController {
  TaskListController({
    Stream<String?>? accountIds,
    UserLocalData? Function(String uid)? dataFor,
  }) : _accountIds = accountIds,
       _dataFor = dataFor ?? _deviceData;

  static TaskListController get to => Get.find();

  static UserLocalData? _deviceData(String uid) =>
      UserLocalData(DeviceValues(), uid);

  final TextEditingController task = TextEditingController();

  var tasks = List<Task>.empty().obs;
  var isLoading = false.obs;

  final Stream<String?>? _accountIds;
  final UserLocalData? Function(String uid) _dataFor;
  StreamSubscription<String?>? _subscription;
  UserLocalData? _owner;
  bool _loading = false;

  @override
  void onInit() {
    super.onInit();
    ever(tasks, (_) => _save());
    final ids =
        _accountIds ??
        FirebaseAuth.instance.authStateChanges().map((user) => user?.uid);
    _subscription = ids.listen(_switchTo);
  }

  void _switchTo(String? uid) {
    _owner = (uid == null || uid.isEmpty) ? null : _dataFor(uid);
    final stored = _owner?.read('task');
    final loaded = <Task>[];
    if (stored is List) {
      for (final item in stored) {
        if (item is Task) {
          loaded.add(item);
        } else if (item is Map) {
          loaded.add(Task.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    // Loading what is already stored must never write it back: if the read
    // came up empty for any reason, writing would erase the saved tasks.
    _loading = true;
    try {
      tasks.assignAll(loaded);
    } finally {
      _loading = false;
    }
  }

  void _save() {
    if (_loading) return;
    _owner?.write('task', [for (final t in tasks) t.toJson()]);
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
