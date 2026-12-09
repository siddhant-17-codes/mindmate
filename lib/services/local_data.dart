import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_storage/get_storage.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// The phone's key-value storage, as the engine sees it.
class DeviceValues implements KeyValues {
  DeviceValues([GetStorage? box]) : _box = box ?? GetStorage();

  final GetStorage _box;

  @override
  Object? read(String key) => _box.read<Object?>(key);

  @override
  Future<void> write(String key, Object? value) => _box.write(key, value);

  @override
  Future<void> remove(String key) => _box.remove(key);

  @override
  Iterable<String> get keys => _box.getKeys<Iterable<dynamic>>().cast<String>();
}

/// The signed-in person's own slice of local storage, or null when nobody is
/// signed in (then nothing is read and nothing is written).
UserLocalData? currentUserLocalData() {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null || uid.isEmpty) return null;
  return UserLocalData(DeviceValues(), uid);
}

/// Today's priority task for the signed-in person, trimmed, or null.
String? todaysPriorityText() {
  final text = currentUserLocalData()?.read('taskText');
  if (text is! String) return null;
  final trimmed = text.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Records that the signed-in person opened the app now.
Future<void> markVisitedNow() async {
  await currentUserLocalData()?.write(
    'prevDate',
    DateTime.now().toUtc().toIso8601String(),
  );
}
