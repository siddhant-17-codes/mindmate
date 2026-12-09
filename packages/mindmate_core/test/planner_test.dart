import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

Map<String, Object?> task(String text, {bool done = false}) {
  return {'text': text, 'done': done};
}

void main() {
  group('sanitized', () {
    test('keeps a normal list as it is', () {
      final call = {'text': 'Call', 'done': true, 'dueDate': '2026-12-11'};
      final input = PlannerData(
        tasks: [task('Read'), call],
        priority: 'Finish the report',
      );

      final data = input.sanitized();
      expect(data.tasks, hasLength(2));
      expect(data.tasks[1]['dueDate'], '2026-12-11');
      expect(data.tasks[1]['done'], true);
      expect(data.priority, 'Finish the report');
    });

    test('cuts long texts to the limit', () {
      final long = 'a' * (plannerMaxTextChars + 50);
      final data = PlannerData(tasks: [task(long)], priority: long);

      final clean = data.sanitized();
      expect(clean.tasks.single['text'], hasLength(plannerMaxTextChars));
      expect(clean.priority, hasLength(plannerMaxTextChars));
    });

    test('caps the number of tasks', () {
      final many = [for (var i = 0; i < 250; i++) task('t$i')];

      final clean = PlannerData(tasks: many).sanitized();
      expect(clean.tasks, hasLength(plannerMaxTasks));
    });

    test('drops a blank priority and a missing due date', () {
      final undated = {'text': 'x', 'done': false, 'dueDate': null};
      final input = PlannerData(tasks: [undated], priority: '   ');

      final data = input.sanitized();
      expect(data.priority, isNull);
      expect(data.tasks.single.containsKey('dueDate'), isFalse);
    });

    test('turns a missing text or done flag into safe values', () {
      final odd = <String, Object?>{'done': 'yes'};

      final data = PlannerData(tasks: [odd]).sanitized();
      expect(data.tasks.single, {'text': '', 'done': false});
    });
  });

  group('reading what was stored', () {
    test('fromJson reads items and priority', () {
      final saved = {
        'items': [task('A')],
        'priority': 'Study',
      };

      final data = PlannerData.fromJson(saved);
      expect(data.tasks.single['text'], 'A');
      expect(data.priority, 'Study');
    });

    test('fromJson survives missing or odd values', () {
      final data = PlannerData.fromJson({'items': 'nope', 'priority': 5});

      expect(data.tasks, isEmpty);
      expect(data.priority, isNull);
      expect(data.isEmpty, isTrue);
    });

    test('fromLocal reads the older on-phone copy', () {
      final data = PlannerData.fromLocal([task('Old task')], 'Old priority');

      expect(data.tasks.single['text'], 'Old task');
      expect(data.priority, 'Old priority');
    });

    test('fromLocal skips entries that are not maps', () {
      final data = PlannerData.fromLocal([1, 'x', task('Real')], null);

      expect(data.tasks, hasLength(1));
    });
  });

  group('moving an older on-phone copy into the account', () {
    final local = PlannerData(tasks: [task('From phone')], priority: 'P');
    final remote = PlannerData(tasks: [task('From account')]);

    test('an empty account takes the phone copy once', () {
      expect(shouldMigrateLocalPlanner(account: null, local: local), isTrue);
      expect(choosePlanner(account: null, local: local), same(local));
    });

    test('an account that has data always wins', () {
      final move = shouldMigrateLocalPlanner(account: remote, local: local);
      expect(move, isFalse);
      expect(choosePlanner(account: remote, local: local), same(remote));
    });

    test('an account saved as empty is not refilled from the phone', () {
      const emptied = PlannerData();

      final move = shouldMigrateLocalPlanner(account: emptied, local: local);
      expect(move, isFalse);
      expect(choosePlanner(account: emptied, local: local), same(emptied));
    });

    test('nothing on either side gives an empty list', () {
      expect(shouldMigrateLocalPlanner(account: null, local: null), isFalse);
      expect(choosePlanner(account: null, local: null).isEmpty, isTrue);
      final blank = PlannerData.fromLocal(null, null);
      expect(shouldMigrateLocalPlanner(account: null, local: blank), isFalse);
    });
  });
}
