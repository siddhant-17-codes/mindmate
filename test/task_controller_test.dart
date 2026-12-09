// Tasks and the daily priority follow the signed-in account: no Firebase, no
// phone storage, just in-memory stand-ins.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mindmate/controllers/task_controller.dart';
import 'package:mindmate/models/task_model.dart';
import 'package:mindmate_core/mindmate_core.dart';

class MemoryValues implements KeyValues {
  final map = <String, Object?>{};

  @override
  Object? read(String key) => map[key];

  @override
  Future<void> write(String key, Object? value) async => map[key] = value;

  @override
  Future<void> remove(String key) async => map.remove(key);

  @override
  Iterable<String> get keys => map.keys.toList();
}

class MemoryPlanner implements PlannerStore {
  MemoryPlanner([this.saved]);

  PlannerData? saved;
  int saves = 0;
  bool failLoad = false;
  Completer<void>? gate;

  @override
  Future<PlannerData?> load() async {
    if (gate != null) await gate!.future;
    if (failLoad) throw StateError('offline');
    return saved;
  }

  @override
  Future<void> save(PlannerData data) async {
    saves++;
    saved = data;
  }
}

Future<void> settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Map<String, Object?> item(String text) => {'text': text, 'done': false};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryValues values;
  late Map<String, MemoryPlanner> stores;
  late StreamController<String?> accounts;
  late TaskListController controller;

  setUp(() {
    values = MemoryValues();
    stores = {};
    accounts = StreamController<String?>.broadcast();
    controller = TaskListController(
      accountIds: accounts.stream,
      dataFor: (uid) => UserLocalData(values, uid),
      storeFor: (uid) => stores.putIfAbsent(uid, MemoryPlanner.new),
    );
    controller.onInit();
  });

  tearDown(() {
    controller.onClose();
    accounts.close();
    Get.reset();
  });

  Future<void> signIn(String? uid) async {
    accounts.add(uid);
    await settle();
  }

  List<String?> texts() => controller.tasks.map((t) => t.text).toList();

  MemoryPlanner store(String uid) => stores.putIfAbsent(uid, MemoryPlanner.new);

  test('a signed-in account gets its saved tasks and priority', () async {
    store('a').saved = PlannerData(tasks: [item('Read')], priority: 'Study');

    await signIn('a');

    expect(texts(), ['Read']);
    expect(controller.priority.value, 'Study');
  });

  test('loading never writes what it loaded back', () async {
    store('a').saved = PlannerData(tasks: [item('Read')]);

    await signIn('a');

    expect(store('a').saves, 0);
  });

  test('a second account on the same phone starts with no tasks', () async {
    await signIn('a');
    controller.addTask('A task');
    await signIn(null);
    await signIn('b');

    expect(texts(), isEmpty);
    expect(controller.priority.value, isNull);
  });

  test('signing out empties the list and the priority', () async {
    store('a').saved = PlannerData(tasks: [item('Read')], priority: 'Study');
    await signIn('a');

    await signIn(null);

    expect(texts(), isEmpty);
    expect(controller.priority.value, isNull);
  });

  test('an added task is saved to the account', () async {
    await signIn('a');

    expect(controller.addTask('Buy milk'), isTrue);
    await settle();

    final saved = store('a').saved!;
    expect(saved.tasks.single['text'], 'Buy milk');
    expect(saved.tasks.single['done'], false);
  });

  test('an account gets its own tasks back when it signs in again', () async {
    await signIn('a');
    controller.addTask('A task');
    await settle();
    await signIn(null);
    await signIn('b');
    controller.addTask('B task');
    await settle();

    await signIn('a');
    expect(texts(), ['A task']);

    await signIn('b');
    expect(texts(), ['B task']);
  });

  test('nothing is saved while nobody is signed in', () async {
    await signIn(null);
    controller.tasks.add(Task(text: 'stray'));
    await settle();

    expect(stores, isEmpty);
    expect(values.map, isEmpty);
  });

  test('nothing is saved when the account could not be read', () async {
    store('a')
      ..saved = PlannerData(tasks: [item('Precious')])
      ..failLoad = true;

    await signIn('a');
    controller.tasks.add(Task(text: 'typed too early'));
    await settle();

    expect(controller.loadFailed.value, isTrue);
    expect(store('a').saves, 0);
    expect(store('a').saved!.tasks.single['text'], 'Precious');
  });

  test('retry loads the list once the account can be read', () async {
    store('a')
      ..saved = PlannerData(tasks: [item('Precious')])
      ..failLoad = true;
    await signIn('a');

    store('a').failLoad = false;
    await controller.retry();
    await settle();

    expect(controller.loadFailed.value, isFalse);
    expect(texts(), ['Precious']);
  });

  test('an older copy on the phone moves into an empty account', () async {
    values.map['user.a.task'] = [item('From phone')];
    values.map['user.a.taskText'] = 'Old priority';

    await signIn('a');

    expect(texts(), ['From phone']);
    expect(controller.priority.value, 'Old priority');
    expect(store('a').saved!.tasks.single['text'], 'From phone');
    expect(store('a').saved!.priority, 'Old priority');
    expect(values.map, isEmpty);
  });

  test('an account that has data is not mixed with the phone copy', () async {
    store('a').saved = PlannerData(tasks: [item('From account')]);
    values.map['user.a.task'] = [item('From phone')];

    await signIn('a');

    expect(texts(), ['From account']);
    expect(store('a').saves, 0);
  });

  test('a priority set before the list loads is kept and saved', () async {
    store('a')
      ..saved = PlannerData(tasks: [item('Read')], priority: 'Old')
      ..gate = Completer<void>();
    accounts.add('a');
    await settle();

    await controller.setPriority('New priority');
    store('a').gate!.complete();
    await settle();

    expect(controller.priority.value, 'New priority');
    expect(store('a').saved!.priority, 'New priority');
    expect(store('a').saved!.tasks.single['text'], 'Read');
  });

  test('a priority set after loading is saved', () async {
    await signIn('a');

    await controller.setPriority('  Finish the report  ');

    expect(controller.priority.value, 'Finish the report');
    expect(store('a').saved!.priority, 'Finish the report');
  });

  test('a slow load for one account never shows in the next', () async {
    store('a')
      ..saved = PlannerData(tasks: [item('A task')])
      ..gate = Completer<void>();
    accounts.add('a');
    await settle();

    await signIn('b');
    store('a').gate!.complete();
    await settle();

    expect(texts(), isEmpty);
  });

  test('blank tasks are refused and long ones are cut', () async {
    await signIn('a');

    expect(controller.addTask('   '), isFalse);
    expect(controller.addTask('a' * 500), isTrue);

    expect(controller.tasks.single.text, hasLength(plannerMaxTextChars));
  });

  test('the list stops at the maximum size', () async {
    await signIn('a');
    for (var i = 0; i < plannerMaxTasks; i++) {
      controller.addTask('t$i');
    }

    expect(controller.addTask('one too many'), isFalse);
    expect(controller.tasks, hasLength(plannerMaxTasks));
  });

  test('renaming a task saves the new text', () async {
    store('a').saved = PlannerData(tasks: [item('Old')]);
    await signIn('a');

    controller.renameTask(0, 'New');
    await settle();

    expect(store('a').saved!.tasks.single['text'], 'New');
  });
}
