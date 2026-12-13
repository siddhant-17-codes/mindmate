import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate/app/clock.dart';
import 'package:mindmate/features/circle/check_on_me.dart';
import 'package:mindmate/features/pattern/pattern_data.dart';
import 'package:mindmate/features/practices/practice_data.dart';
import 'package:mindmate/features/practices/audio.dart';
import 'package:mindmate/features/practices/moment_page.dart';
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

/// Records what would have played.
class FakeAudio implements AudioBackend {
  final calls = <String>[];
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration>.broadcast();
  final _complete = StreamController<void>.broadcast();

  /// Ends the current track, as the player does.
  void complete() => _complete.add(null);

  @override
  Future<void> playMusic(String asset, double volume) async =>
      calls.add('music $asset');
  @override
  Future<void> pauseMusic() async => calls.add('pause');
  @override
  Future<void> resumeMusic() async => calls.add('resume');
  @override
  Future<void> stopMusic() async => calls.add('stop music');
  @override
  Future<void> seekMusic(Duration to) async => calls.add('seek ${to.inSeconds}');
  @override
  Future<void> setMusicVolume(double v) async {}
  @override
  Stream<Duration> get musicPosition => _position.stream;
  @override
  Stream<Duration> get musicDuration => _duration.stream;
  @override
  Stream<void> get musicComplete => _complete.stream;
  @override
  Future<void> startLayer(String asset, double volume) async =>
      calls.add('layer $asset');
  @override
  Future<void> setLayerVolume(double v) async {}
  @override
  Future<void> stopLayer() async => calls.add('stop layer');
  @override
  Future<void> oneShot(String asset, double volume) async =>
      calls.add('shot $asset');
  @override
  void dispose() {}
}

class FakeJournal implements JournalStore {
  FakeJournal([List<JournalEntry> start = const []]) : entries = [...start];

  /// The text of each page saved.
  final added = <String>[];

  /// Every page the store holds.
  final List<JournalEntry> entries;

  /// When set, every call throws it (a refused or unreachable server).
  Object? failWith;

  void _check() {
    final problem = failWith;
    if (problem != null) throw problem;
  }

  @override
  Future<List<JournalEntry>> load() async {
    _check();
    return [...entries];
  }

  @override
  Future<JournalEntry> add(
    String text,
    DateTime createdAt, {
    String title = '',
    String kind = 'free',
    PageStyle style = const PageStyle(),
    bool pinned = false,
  }) async {
    _check();
    added.add(text);
    final e = JournalEntry(
      id: 'j${added.length}',
      text: text,
      createdAt: createdAt,
      title: title,
      kind: kind,
      style: style,
      pinned: pinned,
    );
    entries.add(e);
    return e;
  }

  @override
  Future<void> update(JournalEntry entry) async {
    _check();
    final i = entries.indexWhere((e) => e.id == entry.id);
    if (i >= 0) {
      entries[i] = entry;
    } else {
      entries.add(entry);
    }
  }

  @override
  Future<void> restore(JournalEntry entry) async => entries.add(entry);

  @override
  Future<void> remove(String id) async {
    _check();
    entries.removeWhere((e) => e.id == id);
  }
}

/// Overrides for the stores the main screens read, plus a fixed clock.
List<Override> dataOverrides({
  required DateTime now,
  FakeScreenings? screenings,
  FakeSignals? signals,
  FakeCircle? circle,
  FakeSteps? steps,
  FakeSessions? sessions,
  FakeAudio? audio,
  FakeJournal? journal,
  List<Uri>? launched,
}) => [
  audioBackendProvider.overrideWithValue(audio ?? FakeAudio()),
  journalBookProvider.overrideWithValue(JournalBook(journal ?? FakeJournal())),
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
