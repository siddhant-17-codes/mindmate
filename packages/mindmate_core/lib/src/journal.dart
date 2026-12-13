/// The journal: entries kept in the person's own account.
///
/// The engine owns the rules (what may be saved, the order, undoing a
/// delete, the safety check on what was written); the app plugs in the
/// database, tests plug in memory.
library;

import 'journal_sync.dart';
import 'safety_rules.dart';

/// The most characters one entry may hold. The database rule allows the
/// same number.
const journalMaxChars = 10000;

/// The longest title a page may have.
const journalMaxTitle = 120;

/// The calendar day of [time] in the person's own time zone, as
/// `YYYY-MM-DD`.
String journalDay(DateTime time) {
  final local = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)}';
}

/// The fonts a page can use (ids; the app maps each to a typeface).
const writingFonts = ['serif', 'clean', 'hand', 'hindi', 'type', 'poem'];

/// The page colours a page can use.
const writingPapers = ['night', 'day', 'parchment', 'moon'];

/// How a page looks: set once per page, not word by word.
class PageStyle {
  const PageStyle({
    this.font = 'serif',
    this.size = 1,
    this.align = 'left',
    this.paper = 'night',
    this.spacing = 1,
  });

  /// One of [writingFonts].
  final String font;

  /// Text size, 0 (small) to 3 (very large).
  final int size;

  /// `left` or `center`.
  final String align;

  /// One of [writingPapers].
  final String paper;

  /// Line spacing, 0 (tight) to 2 (airy).
  final int spacing;

  /// A style from stored values; anything unknown falls back to the default,
  /// so a page written by a newer version still opens.
  factory PageStyle.from({
    Object? font,
    Object? size,
    Object? align,
    Object? paper,
    Object? spacing,
  }) {
    const d = PageStyle();
    int pick(Object? v, int max, int fallback) =>
        v is int && v >= 0 && v <= max ? v : fallback;
    return PageStyle(
      font: writingFonts.contains(font) ? font as String : d.font,
      size: pick(size, 3, d.size),
      align: align == 'center' ? 'center' : 'left',
      paper: writingPapers.contains(paper) ? paper as String : d.paper,
      spacing: pick(spacing, 2, d.spacing),
    );
  }

  PageStyle copyWith({
    String? font,
    int? size,
    String? align,
    String? paper,
    int? spacing,
  }) => PageStyle.from(
    font: font ?? this.font,
    size: size ?? this.size,
    align: align ?? this.align,
    paper: paper ?? this.paper,
    spacing: spacing ?? this.spacing,
  );

  @override
  bool operator ==(Object other) =>
      other is PageStyle &&
      other.font == font &&
      other.size == size &&
      other.align == align &&
      other.paper == paper &&
      other.spacing == spacing;

  @override
  int get hashCode => Object.hash(font, size, align, paper, spacing);
}

/// One saved entry (a "page").
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.text,
    required this.createdAt,
    this.title = '',
    this.kind = 'free',
    this.style = const PageStyle(),
    this.pinned = false,
    this.updatedAt,
  });

  final String id;
  final String text;
  final DateTime createdAt;

  /// Empty means the first line of the text is used (see [entryTitle]).
  final String title;

  /// The writing purpose it was written for (`free`, `poem`, `reframe`…).
  final String kind;
  final PageStyle style;
  final bool pinned;

  /// Set when the page was edited after it was first saved.
  final DateTime? updatedAt;

  JournalEntry copyWith({
    String? text,
    String? title,
    PageStyle? style,
    bool? pinned,
    DateTime? updatedAt,
  }) => JournalEntry(
    id: id,
    text: text ?? this.text,
    createdAt: createdAt,
    title: title ?? this.title,
    kind: kind,
    style: style ?? this.style,
    pinned: pinned ?? this.pinned,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// The words a page is known by: its title, else its first line.
String entryTitle(JournalEntry e, {int max = 60}) {
  final title = e.title.trim();
  if (title.isNotEmpty) return title;
  for (final line in e.text.split('\n')) {
    final t = line.trim();
    if (t.isNotEmpty) {
      return t.length <= max ? t : '${t.substring(0, max - 1)}…';
    }
  }
  return 'Untitled';
}

/// Where entries are kept.
abstract interface class JournalStore {
  /// Every saved entry, in any order.
  Future<List<JournalEntry>> load();

  /// Saves a new entry and returns it with its id.
  Future<JournalEntry> add(
    String text,
    DateTime createdAt, {
    String title = '',
    String kind = 'free',
    PageStyle style = const PageStyle(),
    bool pinned = false,
  });

  /// Writes an edited entry (same id and creation time).
  Future<void> update(JournalEntry entry);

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
  const JournalSave(
    this.status, {
    this.entry,
    this.risk = RiskLevel.none,
    this.error,
  });

  final JournalSaveStatus status;
  final JournalEntry? entry;
  final RiskLevel risk;

  /// Why the store refused, when [status] is `failed`. The app turns this
  /// into a message; the engine does not look inside it.
  final Object? error;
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

  /// How many changes are only on this phone so far. Zero when the store
  /// keeps no phone copy.
  int get unsynced {
    final store = _store;
    return store is JournalSyncStatus ? store.unsynced : 0;
  }

  /// Why the last backup failed, if it did.
  Object? get syncProblem {
    final store = _store;
    return store is JournalSyncStatus ? store.syncProblem : null;
  }

  /// Loads the entries from the store.
  ///
  /// A store with a phone copy shows that first: [onEarly] runs as soon as
  /// the pages on the phone are in, before the online copy has answered.
  Future<void> open({void Function()? onEarly}) async {
    final store = _store;
    if (store is JournalSyncStatus) {
      try {
        _fill(await store.loadLocal());
        onEarly?.call();
      } catch (_) {
        // The full load below says what went wrong.
      }
    }
    _fill(await _store.load());
  }

  void _fill(List<JournalEntry> loaded) {
    final sorted = [...loaded]..sort(_newestFirst);
    _entries
      ..clear()
      ..addAll(sorted);
    _lastDeleted = null;
  }

  /// Saves [raw] as a new entry and checks it with the safety phrases.
  Future<JournalSave> save(
    String raw, {
    String title = '',
    String kind = 'free',
    PageStyle style = const PageStyle(),
  }) async {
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
      entry = await _store.add(
        text,
        (clock ?? DateTime.now)(),
        title: _cleanTitle(title),
        kind: kind,
        style: style,
      );
    } catch (e) {
      return JournalSave(JournalSaveStatus.failed, risk: risk, error: e);
    }
    _entries.add(entry);
    _entries.sort(_newestFirst);
    return JournalSave(JournalSaveStatus.saved, entry: entry, risk: risk);
  }

  String _cleanTitle(String raw) {
    final t = raw.trim();
    return t.length <= journalMaxTitle ? t : t.substring(0, journalMaxTitle);
  }

  /// Saves changes to the page [id]: its words, title or look. The safety
  /// check runs on the new words, like for a new page.
  Future<JournalSave> update(
    String id, {
    String? text,
    String? title,
    PageStyle? style,
  }) async {
    final index = _entries.indexWhere((e) => e.id == id);
    if (index < 0) return const JournalSave(JournalSaveStatus.failed);
    final trimmed = text?.trim();
    if (trimmed != null && trimmed.isEmpty) {
      return const JournalSave(JournalSaveStatus.empty);
    }
    if (trimmed != null && trimmed.length > journalMaxChars) {
      return const JournalSave(JournalSaveStatus.tooLong);
    }
    final risk =
        trimmed == null
            ? RiskLevel.none
            : rules?.check(trimmed).level ?? RiskLevel.none;
    final next = _entries[index].copyWith(
      text: trimmed,
      title: title == null ? null : _cleanTitle(title),
      style: style,
      updatedAt: (clock ?? DateTime.now)(),
    );
    try {
      await _store.update(next);
    } catch (e) {
      return JournalSave(JournalSaveStatus.failed, risk: risk, error: e);
    }
    _entries[index] = next;
    return JournalSave(JournalSaveStatus.saved, entry: next, risk: risk);
  }

  /// Pins or unpins a page. False means nothing changed.
  Future<bool> setPinned(String id, bool pinned) async {
    final index = _entries.indexWhere((e) => e.id == id);
    if (index < 0) return false;
    final next = _entries[index].copyWith(pinned: pinned);
    try {
      await _store.update(next);
    } catch (_) {
      return false;
    }
    _entries[index] = next;
    return true;
  }

  /// The pages that match [query] (in the words or title) and [kind], pinned
  /// ones first, then newest first.
  List<JournalEntry> find({String query = '', String? kind}) {
    final q = query.trim().toLowerCase();
    final out =
        _entries.where((e) {
          if (kind != null && e.kind != kind) return false;
          if (q.isEmpty) return true;
          return e.text.toLowerCase().contains(q) ||
              e.title.toLowerCase().contains(q);
        }).toList();
    // Stable: the list is already newest first.
    return [...out.where((e) => e.pinned), ...out.where((e) => !e.pinned)];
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
