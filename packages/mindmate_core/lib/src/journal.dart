/// The journal: entries kept in the person's own account.
///
/// The engine owns the rules (what may be saved, the order, undoing a
/// delete, the safety check on what was written); the app plugs in the
/// database, tests plug in memory.
library;

import 'safety_rules.dart';

/// The most characters one entry may hold. The database rule allows the
/// same number.
const journalMaxChars = 10000;

/// The calendar day of [time] in the person's own time zone, as
/// `YYYY-MM-DD`.
String journalDay(DateTime time) {
  final local = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)}';
}

/// One saved entry.
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String text;
  final DateTime createdAt;
}

/// Where entries are kept.
abstract interface class JournalStore {
  /// Every saved entry, in any order.
  Future<List<JournalEntry>> load();

  /// Saves a new entry and returns it with its id.
  Future<JournalEntry> add(String text, DateTime createdAt);

  /// Puts back a deleted entry with its original id and time.
  Future<void> restore(JournalEntry entry);

  /// Deletes an entry. A missing entry is not an error.
  Future<void> remove(String id);
}

enum JournalSaveStatus { saved, empty, tooLong, failed }

/// The outcome of [JournalBook.save].
///
/// [risk] is set even when saving failed: someone who wrote about wanting to
/// die must see the helpline whether or not the phone could save the text.
class JournalSave {
  const JournalSave(this.status, {this.entry, this.risk = RiskLevel.none});

  final JournalSaveStatus status;
  final JournalEntry? entry;
  final RiskLevel risk;
}

int _newestFirst(JournalEntry a, JournalEntry b) {
  final byTime = b.createdAt.compareTo(a.createdAt);
  return byTime != 0 ? byTime : b.id.compareTo(a.id);
}

/// One person's journal.
class JournalBook {
  JournalBook(this._store, {this.rules, this.clock});

  final JournalStore _store;

  /// The on-device safety phrases. May be set after the book is created,
  /// once they have loaded.
  SafetyRules? rules;

  /// Tests set this; the app uses the real clock.
  final DateTime Function()? clock;

  final List<JournalEntry> _entries = [];
  JournalEntry? _lastDeleted;

  /// Entries, newest first.
  List<JournalEntry> get entries => List.unmodifiable(_entries);

  /// Loads the entries from the store.
  Future<void> open() async {
    final loaded = [...await _store.load()];
    loaded.sort(_newestFirst);
    _entries.clear();
    _entries.addAll(loaded);
    _lastDeleted = null;
  }

  /// Saves [raw] as a new entry and checks it with the safety phrases.
  Future<JournalSave> save(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) {
      return const JournalSave(JournalSaveStatus.empty);
    }
    if (text.length > journalMaxChars) {
      return const JournalSave(JournalSaveStatus.tooLong);
    }
    final risk = rules?.check(text).level ?? RiskLevel.none;
    final JournalEntry entry;
    try {
      entry = await _store.add(text, (clock ?? DateTime.now)());
    } catch (_) {
      return JournalSave(JournalSaveStatus.failed, risk: risk);
    }
    _entries.add(entry);
    _entries.sort(_newestFirst);
    return JournalSave(JournalSaveStatus.saved, entry: entry, risk: risk);
  }

  /// Deletes an entry; [undoDelete] can bring it back. False means nothing
  /// changed (unknown entry, or the store refused).
  Future<bool> delete(String id) async {
    final index = _entries.indexWhere((e) => e.id == id);
    if (index < 0) {
      return false;
    }
    try {
      await _store.remove(id);
    } catch (_) {
      return false;
    }
    _lastDeleted = _entries.removeAt(index);
    return true;
  }

  /// Brings back the entry deleted last, with its original time.
  Future<bool> undoDelete() async {
    final entry = _lastDeleted;
    if (entry == null) {
      return false;
    }
    try {
      await _store.restore(entry);
    } catch (_) {
      return false;
    }
    _lastDeleted = null;
    _entries.add(entry);
    _entries.sort(_newestFirst);
    return true;
  }
}
