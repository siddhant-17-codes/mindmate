/// Per-account data kept on the phone (today's priority task, the task list,
/// when the person last opened the app).
///
/// Everything is stored under a key that starts with the account id, so two
/// people using the same phone never see each other's data, and one account's
/// data can be wiped without touching anything else.
library;

/// What the engine needs from the phone's key-value storage. The app plugs in
/// GetStorage, tests plug in a map.
abstract interface class KeyValues {
  Object? read(String key);

  Future<void> write(String key, Object? value);

  Future<void> remove(String key);

  Iterable<String> get keys;
}

/// Keys used before data was stored per account. Nobody can tell whose they
/// are, so they are deleted instead of being handed to the next person who
/// signs in.
const legacyLocalKeys = <String>['task', 'taskText', 'prevDate'];

/// Deletes the keys from [legacyLocalKeys]. Safe to run on every launch.
Future<void> removeLegacyLocalKeys(KeyValues values) async {
  for (final key in legacyLocalKeys) {
    if (values.keys.contains(key)) await values.remove(key);
  }
}

/// One account's slice of the phone's storage.
class UserLocalData {
  UserLocalData(this._values, this.uid) {
    if (uid.isEmpty) {
      throw ArgumentError.value(uid, 'uid', 'must not be empty');
    }
  }

  final KeyValues _values;
  final String uid;

  String get _prefix => 'user.$uid.';

  Object? read(String name) => _values.read('$_prefix$name');

  Future<void> write(String name, Object? value) =>
      _values.write('$_prefix$name', value);

  Future<void> remove(String name) => _values.remove('$_prefix$name');

  /// Removes everything stored for this account (used when it is deleted).
  Future<void> eraseAll() async {
    final own = _values.keys.where((key) => key.startsWith(_prefix)).toList();
    for (final key in own) {
      await _values.remove(key);
    }
  }
}
