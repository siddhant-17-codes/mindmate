/// The task list and today's priority, kept in the person's own account.
///
/// The engine owns what is allowed (how many tasks, how long they may be)
/// and how an older on-phone copy moves into the account; the app plugs in
/// the database, tests plug in memory.
library;

/// The most tasks one list may hold. The database rule allows the same.
const plannerMaxTasks = 200;

/// The most characters one task or the priority may hold.
const plannerMaxTextChars = 200;

/// A person's task list and today's priority.
///
/// Tasks stay plain JSON maps (`text`, `done`, optional `dueDate` as an ISO
/// string) so the app's own task type can convert to and from them.
class PlannerData {
  const PlannerData({this.tasks = const [], this.priority});

  final List<Map<String, Object?>> tasks;
  final String? priority;

  bool get isEmpty =>
      tasks.isEmpty && (priority == null || priority!.trim().isEmpty);

  /// A copy that always fits the database rules: at most [plannerMaxTasks]
  /// tasks, texts cut to [plannerMaxTextChars], a blank priority removed.
  PlannerData sanitized() {
    final cleaned = <Map<String, Object?>>[];
    for (final task in tasks.take(plannerMaxTasks)) {
      final text = task['text'];
      final due = task['dueDate'];
      cleaned.add({
        'text': text is String ? _cut(text) : '',
        'done': task['done'] == true,
        if (due is String && due.isNotEmpty) 'dueDate': due,
      });
    }
    final trimmed = priority?.trim() ?? '';
    return PlannerData(
      tasks: cleaned,
      priority: trimmed.isEmpty ? null : _cut(trimmed),
    );
  }

  static String _cut(String text) =>
      text.length <= plannerMaxTextChars
          ? text
          : text.substring(0, plannerMaxTextChars);

  /// Reads what a store returned. Anything unreadable is skipped.
  factory PlannerData.fromJson(Map<String, Object?> json) {
    final items = json['items'];
    final priority = json['priority'];
    return PlannerData(
      tasks: _readTasks(items),
      priority: priority is String ? priority : null,
    );
  }

  /// The copy that older versions kept on the phone: a list of task maps and
  /// the priority text.
  factory PlannerData.fromLocal(Object? tasks, Object? priority) {
    return PlannerData(
      tasks: _readTasks(tasks),
      priority: priority is String ? priority : null,
    );
  }

  Map<String, Object?> toJson() => {'items': tasks, 'priority': priority};

  static List<Map<String, Object?>> _readTasks(Object? raw) {
    final result = <Map<String, Object?>>[];
    if (raw is! List) return result;
    for (final item in raw) {
      if (item is Map) {
        result.add({for (final e in item.entries) '${e.key}': e.value});
      }
    }
    return result;
  }
}

/// Where the list is kept.
abstract interface class PlannerStore {
  /// What is saved in the account, or null if nothing was saved yet.
  /// Throws when the account cannot be read: the caller must then not save,
  /// or an unreadable list would be overwritten by an empty one.
  Future<PlannerData?> load();

  /// Replaces what is saved in the account.
  Future<void> save(PlannerData data);
}

/// True when the account has nothing yet but this phone holds an older copy,
/// so the copy should move into the account (once).
bool shouldMigrateLocalPlanner({PlannerData? account, PlannerData? local}) =>
    account == null && local != null && !local.isEmpty;

/// What to show at sign-in. The account wins when it has anything saved;
/// the phone's older copy is used only to fill an account that has none.
PlannerData choosePlanner({PlannerData? account, PlannerData? local}) {
  if (account != null) return account;
  if (local != null && !local.isEmpty) return local;
  return const PlannerData();
}
