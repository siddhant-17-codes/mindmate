// Tasks follow the signed-in account: no Firebase, no phone storage.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mindmate/controllers/task_controller.dart';
import 'package:mindmate/models/task_model.dart';
import 'package:mindmate_core/mindmate_core.dart';

class MemoryValues implements KeyValues {
  final map = <String, Object?>{};
  int writes = 0;

  @override
  Object? read(String key) => map[key];

  @override
  Future<void> write(String key, Object? value) async {
    writes++;
    map[key] = value;
  }

  @override
  Future<void> remove(String key) async => map.remove(key);

  @override
  Iterable<String> get keys => map.keys.toList();
}

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryValues values;
  late StreamController<String?> accounts;
  late TaskListController controller;

  setUp(() {
    values = MemoryValues();
    accounts = StreamController<String?>.broadcast();
    controller = TaskListController(
      accountIds: accounts.stream,
      dataFor: (uid) => UserLocalData(values, uid),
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

  Future<void> addTask(String text) async {
    controller.tasks.add(Task(text: text));
    await settle();
  }

  List<String?> texts() => controller.tasks.map((t) => t.text).toList();

  test('a second account on the same phone starts with no tasks', () async {
    await signIn('a');
    await addTask('A task');
    expect(texts(), ['A task']);

    await signIn(null);
    await signIn('b');

    expect(texts(), isEmpty);
  });

  test('signing out empties the list', () async {
    await signIn('a');
    await addTask('A task');

    await signIn(null);

    expect(texts(), isEmpty);
  });

  test('an account gets its own tasks back when it signs in again', () async {
    await signIn('a');
    await addTask('A task');
    await signIn(null);
    await signIn('b');
    await addTask('B task');

    await signIn('a');
    expect(texts(), ['A task']);

    await signIn('b');
    expect(texts(), ['B task']);
  });

  test('nothing is saved while nobody is signed in', () async {
    await signIn(null);
    await addTask('stray');

    expect(values.map, isEmpty);
  });

  test('tasks are saved as plain JSON maps', () async {
    await signIn('a');
    await addTask('A task');

    final saved = values.map['user.a.task'];
    expect(saved, isA<List<Object?>>());
    expect((saved as List).single, isA<Map<String, dynamic>>());
  });

  test('saved tasks are loaded after a restart and not written back', () async {
    values.map['user.a.task'] = [
      {'text': 'Task B', 'done': false, 'dueDate': null},
    ];

    await signIn('a');

    expect(texts(), ['Task B']);
    expect(values.writes, 0);
  });
}
