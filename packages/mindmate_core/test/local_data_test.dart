import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

class _MemoryValues implements KeyValues {
  final Map<String, Object?> map = {};

  @override
  Object? read(String key) => map[key];

  @override
  Future<void> write(String key, Object? value) async => map[key] = value;

  @override
  Future<void> remove(String key) async => map.remove(key);

  @override
  Iterable<String> get keys => map.keys.toList();
}

void main() {
  group('UserLocalData', () {
    test('two accounts on one phone never see each other', () async {
      final values = _MemoryValues();
      final alice = UserLocalData(values, 'alice');
      final bob = UserLocalData(values, 'bob');

      await alice.write('taskText', 'Call the doctor');

      expect(alice.read('taskText'), 'Call the doctor');
      expect(bob.read('taskText'), isNull);
    });

    test('eraseAll removes one account and leaves the others', () async {
      final values = _MemoryValues();
      final alice = UserLocalData(values, 'alice');
      final bob = UserLocalData(values, 'bob');
      await alice.write('taskText', 'a');
      await alice.write('task', [1, 2]);
      await bob.write('taskText', 'b');

      await alice.eraseAll();

      expect(alice.read('taskText'), isNull);
      expect(alice.read('task'), isNull);
      expect(bob.read('taskText'), 'b');
    });

    test('ids sharing a start are kept apart', () async {
      final values = _MemoryValues();
      final short = UserLocalData(values, 'ab');
      final long = UserLocalData(values, 'abc');
      await long.write('taskText', 'x');

      await short.eraseAll();

      expect(long.read('taskText'), 'x');
    });

    test('an empty account id is refused', () {
      expect(() => UserLocalData(_MemoryValues(), ''), throwsArgumentError);
    });
  });

  group('removeLegacyLocalKeys', () {
    test('deletes the old shared keys and nothing else', () async {
      final values = _MemoryValues();
      values.map.addAll({
        'task': [1],
        'taskText': 'old',
        'prevDate': '2026-01-01T00:00:00Z',
        'user.alice.taskText': 'keep',
        'unrelated': 1,
      });

      await removeLegacyLocalKeys(values);

      final left = values.map.keys.toSet();
      expect(left, {'user.alice.taskText', 'unrelated'});
    });

    test('is safe to run when nothing is left', () async {
      final values = _MemoryValues();
      await removeLegacyLocalKeys(values);
      expect(values.map, isEmpty);
    });
  });
}
