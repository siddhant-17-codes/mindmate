import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate/app/clock.dart';
import 'package:mindmate/features/circle/check_on_me.dart';
import 'package:mindmate/features/pattern/pattern_data.dart';
import 'package:mindmate/features/practices/practice_data.dart';
import 'package:mindmate/features/practices/sound_player.dart';
import 'package:mindmate_core/mindmate_core.dart';

class FakeScreenings implements ScreeningHistory {
  final items = <ScreeningRecord>[];
  @override
  Stream<List<ScreeningRecord>> watch() => Stream.value(items);
}

class FakeSignals implements SignalStore {
  final stored = <StoredSignal>[];
  final recorded = <String>[];
  final responses = <String>[];

  @override
  Stream<List<StoredSignal>> watchRecent() => Stream.value(stored);

  @override
  Future<void> record(Signal signal, String day) async =>
      recorded.add(signalId(day, signal.kind));

  @override
  Future<void> respond(String id, String response) async =>
      responses.add('$id $response');
}

class FakeCircle implements CircleStore {
  final people = <CirclePerson>[];
  final removed = <String>[];

  @override
  Stream<List<CirclePerson>> watch() => Stream.value(people);

  @override
  Future<void> add(CirclePerson person) async => people.add(person);

  @override
  Future<void> update(CirclePerson person) async {
    final i = people.indexWhere((p) => p.id == person.id);
    if (i >= 0) people[i] = person;
    updated.add(person);
  }

  final updated = <CirclePerson>[];

  @override
  Future<void> remove(String id) async => removed.add(id);
}

class FakeSteps implements StepStore {
  final byDay = <String, SavedStep>{};
  final saved = <(String, SavedStep, bool)>[];

  @override
  Stream<SavedStep?> watch(String day) => Stream.value(byDay[day]);

  @override
  Future<void> save(String day, SavedStep step, {required bool isNew}) async =>
      saved.add((day, step, isNew));
}

class FakeSessions implements SessionStore {
  final items = <PracticeSession>[];
  final added = <PracticeSession>[];

  @override
  Stream<List<PracticeSession>> watchRecent() => Stream.value(items);

  final seconds = <int?>[];

  @override
  Future<void> add(
    String tool, {
    int? seconds,
    int? moodBefore,
    int? change,
  }) async {
    added.add(PracticeSession(tool, moodBefore: moodBefore, change: change));
    this.seconds.add(seconds);
  }
}

class FakeSound implements SoundPlayer {
  final calls = <String>[];

  @override
  Future<void> loop(String name) async => calls.add('loop $name');

  @override
  Future<void> stop({bool fade = true}) async => calls.add('stop');

  @override
  Future<void> chime() async => calls.add('chime');
}

/// Overrides for the stores the main screens read, plus a fixed clock.
List<Override> dataOverrides({
  required DateTime now,
  FakeScreenings? screenings,
  FakeSignals? signals,
  FakeCircle? circle,
  FakeSteps? steps,
  FakeSessions? sessions,
  FakeSound? sound,
  List<Uri>? launched,
}) => [
  soundPlayerProvider.overrideWithValue(sound ?? FakeSound()),
  stepStoreProvider.overrideWithValue(steps ?? FakeSteps()),
  sessionStoreProvider.overrideWithValue(sessions ?? FakeSessions()),
  clockProvider.overrideWith((ref) => Stream.value(now)),
  screeningHistoryProvider.overrideWithValue(screenings ?? FakeScreenings()),
  signalStoreProvider.overrideWithValue(signals ?? FakeSignals()),
  circleStoreProvider.overrideWithValue(circle ?? FakeCircle()),
  launcherProvider.overrideWithValue((uri) async {
    launched?.add(uri);
    return true;
  }),
];
