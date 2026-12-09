import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mindmate/models/task_model.dart';
import 'package:mindmate/services/firebase/planner_service.dart';
import 'package:mindmate/services/local_data.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// The signed-in person's task list and today's priority.
///
/// They live in the person's account, so they survive a reinstall or a new
/// phone. This controller lives for the whole app run, so it follows the
/// signed-in account: when the account changes the list is emptied and the
/// new account's own list is loaded.
///
/// Nothing is saved until the account's list has loaded. A list that could
/// not be read must never be replaced by an empty one.
class TaskListController extends GetxController {
  TaskListController({
    Stream<String?>? accountIds,
    UserLocalData? Function(String uid)? dataFor,
    PlannerStore Function(String uid)? storeFor,
  }) : _accountIds = accountIds,
       _dataFor = dataFor ?? _deviceData,
       _storeFor = storeFor ?? _accountStore;

  static TaskListController get to => Get.find();

  static UserLocalData? _deviceData(String uid) =>
      UserLocalData(DeviceValues(), uid);

  static PlannerStore _accountStore(String uid) => FirestorePlannerStore(uid);

  final TextEditingController task = TextEditingController();

  var tasks = List<Task>.empty().obs;
  var isLoading = false.obs;

  /// Today's priority, or null when none is set.
  final priority = RxnString();

  /// True when the account's list could not be read. The list stays hidden
  /// and read-only until [retry] succeeds.
  final loadFailed = false.obs;

  final Stream<String?>? _accountIds;
  final UserLocalData? Function(String uid) _dataFor;
  final PlannerStore Function(String uid) _storeFor;
  StreamSubscription<String?>? _subscription;
  UserLocalData? _owner;
  PlannerStore? _store;
  int _epoch = 0;
  bool _loaded = false;
  bool _loading = false;
  String? _pendingPriority;

  @override
  void onInit() {
    super.onInit();
    ever(tasks, (_) => _onTasksChanged());
    final ids =
        _accountIds ??
        FirebaseAuth.instance.authStateChanges().map((user) => user?.uid);
    _subscription = ids.listen(_switchTo);
  }

  void _switchTo(String? uid) {
    final epoch = ++_epoch;
    final signedIn = uid != null && uid.isNotEmpty;
    _owner = signedIn ? _dataFor(uid) : null;
    _store = null;
    _loaded = false;
    _pendingPriority = null;
    loadFailed.value = false;
    _setTasks(const []);
    priority.value = null;
    isLoading.value = false;
    if (!signedIn) return;
    _store = _storeFor(uid);
    unawaited(_load(epoch));
  }

  /// Tries again after [loadFailed].
  Future<void> retry() {
    loadFailed.value = false;
    return _load(_epoch);
  }

  Future<void> _load(int epoch) async {
    final store = _store;
    final owner = _owner;
    if (store == null) return;
    isLoading.value = true;
    PlannerData? account;
    try {
      account = await store.load();
    } catch (e) {
      debugPrint('Could not load tasks: $e');
      if (epoch == _epoch) {
        loadFailed.value = true;
        isLoading.value = false;
      }
      return;
    }
    if (epoch != _epoch) return;

    // An older copy kept on this phone moves into an empty account once.
    PlannerData? local;
    if (owner != null) {
      local = PlannerData.fromLocal(owner.read('task'), owner.read('taskText'));
    }
    final migrate = shouldMigrateLocalPlanner(account: account, local: local);
    final chosen = choosePlanner(account: account, local: local);

    _setTasks([for (final item in chosen.tasks) Task.fromJson(item)]);
    priority.value = chosen.priority;
    _loaded = true;
    isLoading.value = false;

    final pending = _pendingPriority;
    _pendingPriority = null;
    if (pending != null) priority.value = pending;

    if (migrate || pending != null) {
      final saved = await _persist();
      if (saved && migrate && owner != null) {
        await owner.remove('task');
        await owner.remove('taskText');
      }
    }
  }

  /// Replaces the list without saving it back: loading what is stored must
  /// never write it again.
  void _setTasks(List<Task> items) {
    _loading = true;
    try {
      tasks.assignAll(items);
    } finally {
      _loading = false;
    }
  }

  void _onTasksChanged() {
    if (_loading || !_loaded) return;
    unawaited(_persist());
  }

  Future<bool> _persist() async {
    final store = _store;
    if (store == null || !_loaded) return false;
    final data = PlannerData(
      tasks: [for (final t in tasks) t.toJson()],
      priority: priority.value,
    );
    try {
      await store.save(data.sanitized());
      return true;
    } catch (e) {
      debugPrint('Could not save tasks: $e');
      return false;
    }
  }

  static String _fit(String text) {
    final trimmed = text.trim();
    return trimmed.length <= plannerMaxTextChars
        ? trimmed
        : trimmed.substring(0, plannerMaxTextChars);
  }

  /// Adds a task. Returns false when nothing was added (blank text, or the
  /// list is full).
  bool addTask(String text) {
    final fitted = _fit(text);
    if (fitted.isEmpty || tasks.length >= plannerMaxTasks) return false;
    tasks.add(Task(text: fitted));
    return true;
  }

  /// Changes the text of the task at [index].
  void renameTask(int index, String text) {
    final fitted = _fit(text);
    if (fitted.isEmpty || index < 0 || index >= tasks.length) return;
    final editing = tasks[index];
    editing.text = fitted;
    tasks[index] = editing;
  }

  /// Sets today's priority and saves it, even if the list is still loading.
  Future<void> setPriority(String text) async {
    final fitted = _fit(text);
    if (fitted.isEmpty) return;
    priority.value = fitted;
    if (!_loaded) {
      _pendingPriority = fitted;
      return;
    }
    await _persist();
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
