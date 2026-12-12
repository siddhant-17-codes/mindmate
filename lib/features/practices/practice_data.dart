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

/// One time a practice was done, with mood before and after when given.
class PracticeSession {
  const PracticeSession(this.tool, {this.moodBefore, this.moodAfter});
  final String tool;
  final int? moodBefore;
  final int? moodAfter;
}

/// `users/{uid}/sessions`: the data behind "what helps you".
abstract interface class SessionStore {
  Stream<List<PracticeSession>> watchRecent();
  Future<void> add(
    String tool, {
    int? seconds,
    int? moodBefore,
    int? moodAfter,
  });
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
    int? moodAfter,
  }) async {
    final col = _mine('sessions');
    if (col == null) return;
    await col
        .add({
          'tool': tool,
          if (seconds != null) 'seconds': seconds.clamp(0, 7200).toInt(),
          if (moodBefore != null) 'moodBefore': moodBefore,
          if (moodAfter != null) 'moodAfter': moodAfter,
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

/// Practice id to (sessions with before and after, average change).
final practiceEffectsProvider = Provider<Map<String, (int, double)>>((ref) {
  final sessions = ref.watch(sessionsProvider).valueOrNull ?? const [];
  final effects = const Insights().toolEffects([
    for (final s in sessions)
      if (s.moodBefore != null && s.moodAfter != null)
        ToolSession(s.tool, s.moodBefore!, s.moodAfter!),
  ]);
  return {for (final e in effects) e.tool: (e.sessions, e.meanDelta)};
});
