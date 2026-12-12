import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

CollectionReference<Map<String, dynamic>>? _mine(String name) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return null;
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection(name);
}

// ---------- today's step ----------

/// Today's step as saved: what it was, and whether it is done.
class SavedStep {
  const SavedStep({required this.title, required this.done});
  final String title;
  final bool done;
}

/// `users/{uid}/steps/{YYYY-MM-DD}`: one step a day.
abstract interface class StepStore {
  Stream<SavedStep?> watch(String day);
  Future<void> save(String day, SavedStep step, {required bool isNew});
}

class FirestoreStepStore implements StepStore {
  @override
  Stream<SavedStep?> watch(String day) {
    final col = _mine('steps');
    if (col == null) return Stream.value(null);
    return col.doc(day).snapshots().map((d) {
      final data = d.data();
      final title = data?['title'];
      if (title is! String) return null;
      return SavedStep(title: title, done: data?['done'] == true);
    });
  }

  @override
  Future<void> save(String day, SavedStep step, {required bool isNew}) async {
    final col = _mine('steps');
    if (col == null) throw StateError('Not signed in');
    await col
        .doc(day)
        .set({
          'title': step.title,
          'day': day,
          'done': step.done,
          'updatedAt': FieldValue.serverTimestamp(),
          if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .timeout(const Duration(seconds: 8), onTimeout: () {});
  }
}

final stepStoreProvider = Provider<StepStore>((ref) => FirestoreStepStore());

final todayStepProvider = StreamProvider.family<SavedStep?, String>(
  (ref, day) => ref.watch(stepStoreProvider).watch(day),
);

// ---------- practice sessions ----------

/// One time a practice was done: how the person felt afterwards compared to
/// before ([change], -1 to 1), and the day's mood when they had checked in.
/// Older sessions saved a mood before and after instead.
class PracticeSession {
  const PracticeSession(
    this.tool, {
    this.change,
    this.moodBefore,
    this.moodAfter,
  });
  final String tool;
  final int? change;
  final int? moodBefore;
  final int? moodAfter;

  /// The change in mood, from either way of saving it.
  int? get delta =>
      change ??
      (moodBefore != null && moodAfter != null ? moodAfter! - moodBefore! : null);
}

/// `users/{uid}/sessions`: the data behind "Helped you N times".
abstract interface class SessionStore {
  Stream<List<PracticeSession>> watchRecent();
  Future<void> add(String tool, {int? seconds, int? moodBefore, int? change});
}

class FirestoreSessionStore implements SessionStore {
  @override
  Stream<List<PracticeSession>> watchRecent() {
    final col = _mine('sessions');
    if (col == null) return Stream.value(const []);
    return col.orderBy('createdAt').limitToLast(200).snapshots().map(
      (snap) => [
        for (final d in snap.docs)
          if (d.data()['tool'] is String)
            PracticeSession(
              d.data()['tool'] as String,
              change: d.data()['change'] as int?,
              moodBefore: d.data()['moodBefore'] as int?,
              moodAfter: d.data()['moodAfter'] as int?,
            ),
      ],
    );
  }

  @override
  Future<void> add(
    String tool, {
    int? seconds,
    int? moodBefore,
    int? change,
  }) async {
    final col = _mine('sessions');
    if (col == null) return;
    await col
        .add({
          'tool': tool,
          if (seconds != null) 'seconds': seconds.clamp(0, 7200).toInt(),
          if (moodBefore != null) 'moodBefore': moodBefore,
          if (change != null) 'change': change,
          'createdAt': FieldValue.serverTimestamp(),
        })
        .timeout(const Duration(seconds: 8));
  }
}

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => FirestoreSessionStore(),
);

final sessionsProvider = StreamProvider<List<PracticeSession>>(
  (ref) => ref.watch(sessionStoreProvider).watchRecent(),
);

/// Practice id to (times it made the person feel better, average change),
/// for practices with at least three rated sessions.
final practiceEffectsProvider = Provider<Map<String, (int, double)>>((ref) {
  final sessions = ref.watch(sessionsProvider).valueOrNull ?? const [];
  final rated = [
    for (final s in sessions)
      if (s.delta case final d?) ToolSession(s.tool, 0, d),
  ];
  final better = <String, int>{};
  for (final s in rated) {
    if (s.delta > 0) better[s.tool] = (better[s.tool] ?? 0) + 1;
  }
  return {
    for (final e in const Insights().toolEffects(rated))
      e.tool: (better[e.tool] ?? 0, e.meanDelta),
  };
});
