import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/clock.dart';
import '../checkin/checkin_store.dart';

CollectionReference<Map<String, dynamic>>? _mine(String name) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return null;
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection(name);
}

// ---------- screenings ----------

/// One saved screening result.
class ScreeningRecord {
  const ScreeningRecord(this.instrument, this.score, this.takenAt);
  final Instrument instrument;
  final int score;
  final DateTime takenAt;
}

abstract interface class ScreeningHistory {
  /// Saved screenings, oldest first.
  Stream<List<ScreeningRecord>> watch();
}

class FirestoreScreeningHistory implements ScreeningHistory {
  @override
  Stream<List<ScreeningRecord>> watch() {
    final col = _mine('screenings');
    if (col == null) return Stream.value(const []);
    return col.orderBy('takenAt').limitToLast(60).snapshots().map((snap) {
      final out = <ScreeningRecord>[];
      for (final d in snap.docs) {
        final data = d.data();
        final score = data['score'];
        final taken = data['takenAt'];
        try {
          final instrument = InstrumentInfo.fromId('${data['instrument']}');
          if (score is int) {
            // A just-saved result has no server time yet: it is from now.
            final when = taken is Timestamp ? taken.toDate() : DateTime.now();
            out.add(ScreeningRecord(instrument, score, when));
          }
        } catch (_) {
          // An unknown instrument is skipped.
        }
      }
      return out;
    });
  }
}

final screeningHistoryProvider = Provider<ScreeningHistory>(
  (ref) => FirestoreScreeningHistory(),
);

final screeningsProvider = StreamProvider<List<ScreeningRecord>>(
  (ref) => ref.watch(screeningHistoryProvider).watch(),
);

// ---------- early signals ----------

/// A signal that was shown, as saved in `users/{uid}/signals`.
class StoredSignal {
  const StoredSignal({
    required this.id,
    required this.day,
    required this.kind,
    this.response,
  });

  /// `YYYY-MM-DD_kind`, so a kind is saved at most once a day.
  final String id;
  final String day;
  final String kind;
  final String? response;
}

String signalId(String day, SignalKind kind) => '${day}_${kind.id}';

abstract interface class SignalStore {
  /// Signals from about the last month.
  Stream<List<StoredSignal>> watchRecent();

  /// Saves that [signal] was shown on [day].
  Future<void> record(Signal signal, String day);

  /// Saves what the person did with it: dismissed, helpful, not_helpful or
  /// messaged_circle.
  Future<void> respond(String id, String response);
}

class FirestoreSignalStore implements SignalStore {
  @override
  Stream<List<StoredSignal>> watchRecent() {
    final col = _mine('signals');
    if (col == null) return Stream.value(const []);
    final from = checkinDay(DateTime.now().subtract(const Duration(days: 35)));
    return col
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: from)
        .snapshots()
        .map(
          (snap) => [
            for (final d in snap.docs)
              if (d.id.length > 11)
                StoredSignal(
                  id: d.id,
                  day: d.id.substring(0, 10),
                  kind: '${d.data()['kind']}',
                  response: d.data()['response'] as String?,
                ),
          ],
        );
  }

  @override
  Future<void> record(Signal signal, String day) async {
    final col = _mine('signals');
    if (col == null) return;
    await col.doc(signalId(day, signal.kind)).set({
      'kind': signal.kind.id,
      'level': signal.level.id,
      'reason': signal.reason,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> respond(String id, String response) async {
    final col = _mine('signals');
    if (col == null) return;
    await col.doc(id).update({'response': response});
  }
}

final signalStoreProvider = Provider<SignalStore>(
  (ref) => FirestoreSignalStore(),
);

final storedSignalsProvider = StreamProvider<List<StoredSignal>>(
  (ref) => ref.watch(signalStoreProvider).watchRecent(),
);

/// A signal to show today, with the id it is saved under.
class ShownSignal {
  const ShownSignal(this.signal, this.id);
  final Signal signal;
  final String id;
}

/// Early Signal for today: whether "your normal" is known yet, and the
/// signals to show.
class SignalState {
  const SignalState(this.report, this.visible);
  final SignalReport report;
  final List<ShownSignal> visible;
}

/// Ids saved (or being saved) in this run of the app.
final _recordedProvider = Provider<Set<String>>((ref) => <String>{});

/// Works out today's signals and saves the ones shown for the first time
/// (that saved date is what keeps the same kind from repeating for a few
/// days).
final earlySignalProvider = Provider<SignalState>((ref) {
  final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
  final checkins = ref.watch(recentCheckinsProvider).valueOrNull ?? const [];
  final screenings = ref.watch(screeningsProvider).valueOrNull ?? const [];
  final storedAsync = ref.watch(storedSignalsProvider);
  final stored = storedAsync.valueOrNull ?? const <StoredSignal>[];
  final todayKey = checkinDay(now);
  final today = dayIndex(todayKey);
  const engine = EarlySignal();

  final moods = moodByDay(checkins);
  final phq = [
    for (final s in screenings)
      if (s.instrument == Instrument.phq9) s.score,
  ];
  final lastShown = <SignalKind, int>{};
  for (final s in stored) {
    if (s.day == todayKey) continue;
    for (final kind in SignalKind.values) {
      if (kind.id != s.kind) continue;
      final d = dayIndex(s.day);
      if (d > (lastShown[kind] ?? -1)) lastShown[kind] = d;
    }
  }
  final report = engine.evaluate(moods, today, screeningScores: phq);
  final due = engine.due(
    moods,
    today,
    screeningScores: phq,
    lastShown: lastShown,
  );
  final byId = {for (final s in stored) s.id: s};
  final recorded = ref.read(_recordedProvider);
  final visible = <ShownSignal>[];
  for (final s in due) {
    final id = signalId(todayKey, s.kind);
    final saved = byId[id];
    if (saved?.response == 'dismissed') continue;
    visible.add(ShownSignal(s, id));
    // Save only once the saved list has loaded, so nothing is saved twice.
    if (saved == null && storedAsync.hasValue && recorded.add(id)) {
      final store = ref.read(signalStoreProvider);
      Future.microtask(
        () => store.record(s, todayKey).catchError((Object _) {
          recorded.remove(id); // try again on the next update
        }),
      );
    }
  }
  return SignalState(report, visible);
});

// ---------- check on me ----------

abstract interface class CircleStore {
  Stream<List<CirclePerson>> watch();
  Future<void> add(CirclePerson person);
  Future<void> update(CirclePerson person);
  Future<void> remove(String id);
}

class FirestoreCircleStore implements CircleStore {
  @override
  Stream<List<CirclePerson>> watch() {
    final col = _mine('circle');
    if (col == null) return Stream.value(const []);
    return col.snapshots().map(
      (snap) => [
        for (final d in snap.docs) CirclePerson.fromFields(d.id, d.data()),
      ].whereType<CirclePerson>().toList(),
    );
  }

  @override
  Future<void> add(CirclePerson person) async {
    final col = _mine('circle');
    if (col == null) throw StateError('Not signed in');
    await col
        .add({...person.toFields(), 'createdAt': FieldValue.serverTimestamp()})
        .timeout(const Duration(seconds: 8));
  }

  @override
  Future<void> update(CirclePerson person) async {
    final col = _mine('circle');
    if (col == null) throw StateError('Not signed in');
    await col
        .doc(person.id)
        .update(person.toFields())
        .timeout(const Duration(seconds: 8));
  }

  @override
  Future<void> remove(String id) async {
    await _mine('circle')?.doc(id).delete();
  }
}

final circleStoreProvider = Provider<CircleStore>(
  (ref) => FirestoreCircleStore(),
);

final circleProvider = StreamProvider<List<CirclePerson>>(
  (ref) => ref.watch(circleStoreProvider).watch(),
);
