/// Keeping the journal on the phone first and backing it up after.
///
/// A page is written to the phone's own copy before anything else, so it
/// can never be lost to a bad signal or a refused upload. The online store
/// gets it next; whatever it could not take stays marked and is sent again
/// the next time the journal opens or something is saved.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'journal.dart';

/// A journal store that keeps a phone copy and can say what is not backed
/// up yet.
abstract interface class JournalSyncStatus implements JournalStore {
  /// How many changes (new, edited or deleted pages) are not backed up yet.
  int get unsynced;

  /// Why the last backup attempt failed; null when it worked or none ran.
  Object? get syncProblem;

  /// The pages held on this phone, without waiting for the online copy.
  Future<List<JournalEntry>> loadLocal();
}

/// The phone's own copy: one piece of text per account.
abstract interface class JournalLocalCopy {
  /// The stored text, or null when nothing has been stored yet.
  Future<String?> read();

  /// Replaces the stored text. Throws when the phone cannot write it.
  Future<void> write(String text);
}

/// A page as plain data for the phone's copy.
Map<String, Object?> journalEntryToJson(JournalEntry e) => {
  'id': e.id,
  'text': e.text,
  'createdAt': e.createdAt.toUtc().toIso8601String(),
  if (e.updatedAt != null) 'updatedAt': e.updatedAt!.toUtc().toIso8601String(),
  'title': e.title,
  'kind': e.kind,
  'font': e.style.font,
  'size': e.style.size,
  'align': e.style.align,
  'paper': e.style.paper,
  'spacing': e.style.spacing,
  'pinned': e.pinned,
};

/// The page stored by [journalEntryToJson]; null when [json] is not one.
JournalEntry? journalEntryFromJson(Object? json) {
  if (json is! Map) return null;
  final id = json['id'];
  final text = json['text'];
  final created = DateTime.tryParse('${json['createdAt']}');
  if (id is! String || id.isEmpty || text is! String || created == null) {
    return null;
  }
  final updated = json['updatedAt'];
  final title = json['title'];
  final kind = json['kind'];
  return JournalEntry(
    id: id,
    text: text,
    createdAt: created,
    updatedAt: updated is String ? DateTime.tryParse(updated) : null,
    title: title is String ? title : '',
    kind: kind is String && kind.isNotEmpty ? kind : 'free',
    style: PageStyle.from(
      font: json['font'],
      size: json['size'],
      align: json['align'],
      paper: json['paper'],
      spacing: json['spacing'],
    ),
    pinned: json['pinned'] == true,
  );
}

/// A journal store that writes to the phone first, then to [remote].
class SyncedJournalStore implements JournalStore, JournalSyncStatus {
  SyncedJournalStore(
    this._remote,
    this._local, {
    this.wait = const Duration(seconds: 8),
    this.loadWait = const Duration(seconds: 4),
    this.quick = const Duration(seconds: 3),
    String Function()? newId,
  }) : _newId = newId ?? _randomId;

  final JournalStore _remote;
  final JournalLocalCopy _local;

  /// The longest one online call may take before it counts as failed.
  final Duration wait;

  /// How long opening the journal waits for the online copy.
  final Duration loadWait;

  /// How long saving waits for the backup before it carries on without it.
  final Duration quick;

  final String Function() _newId;

  final Map<String, JournalEntry> _entries = {};
  final Set<String> _pending = {};
  final Set<String> _removed = {};
  bool _ready = false;
  Object? _problem;
  Future<void>? _flushing;
  Future<void> _writes = Future<void>.value();

  static final _random = math.Random();

  static String _randomId() {
    final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(1 << 30).toRadixString(36);
    return 'p$time$salt';
  }

  @override
  int get unsynced => _pending.length + _removed.length;

  @override
  Object? get syncProblem => _problem;

  Future<void> _open() async {
    if (_ready) return;
    try {
      final raw = await _local.read();
      if (raw != null) _restore(raw);
    } catch (_) {
      // An unreadable copy starts empty; the online copy fills it again.
    }
    _ready = true;
  }

  void _restore(String raw) {
    final data = jsonDecode(raw);
    if (data is! Map) return;
    final pages = data['entries'];
    if (pages is List) {
      for (final p in pages) {
        final e = journalEntryFromJson(p);
        if (e != null) _entries[e.id] = e;
      }
    }
    final pending = data['pending'];
    if (pending is List) {
      _pending.addAll(pending.whereType<String>().where(_entries.containsKey));
    }
    final removed = data['removed'];
    if (removed is List) _removed.addAll(removed.whereType<String>());
  }

  Future<void> _persist() {
    final text = jsonEncode({
      'v': 1,
      'entries': [for (final e in _entries.values) journalEntryToJson(e)],
      'pending': _pending.toList(),
      'removed': _removed.toList(),
    });
    final next = _writes.then((_) => _local.write(text));
    _writes = next.catchError((Object _) {});
    return next;
  }

  /// Sends what is waiting. Only one run at a time.
  Future<void> _flush() {
    return _flushing ??= _send().whenComplete(() => _flushing = null);
  }

  Future<void> _send() async {
    var changed = false;
    try {
      for (final id in _removed.toList()) {
        await _remote.remove(id).timeout(wait);
        _removed.remove(id);
        changed = true;
      }
      for (final id in _pending.toList()) {
        final page = _entries[id];
        if (page == null) {
          _pending.remove(id);
          continue;
        }
        await _remote.update(page).timeout(wait);
        // Edited again while it was on its way: it still has to go.
        if (identical(_entries[id], page)) _pending.remove(id);
        changed = true;
      }
      _problem = null;
    } catch (e) {
      _problem = e;
    }
    if (changed) {
      try {
        await _persist();
      } catch (_) {
        // The marks are rewritten with the next change.
      }
    }
  }

  /// Saves carry on after [quick], even if the backup is still running.
  Future<void> _backUp() => _flush().timeout(quick, onTimeout: () {});

  @override
  Future<List<JournalEntry>> loadLocal() async {
    await _open();
    return [..._entries.values];
  }

  @override
  Future<List<JournalEntry>> load() async {
    await _open();
    try {
      final online = await _remote.load().timeout(loadWait);
      final merged = <String, JournalEntry>{};
      for (final e in online) {
        if (_removed.contains(e.id)) continue;
        merged[e.id] = _pending.contains(e.id) ? (_entries[e.id] ?? e) : e;
      }
      for (final id in _pending) {
        final page = _entries[id];
        if (page != null) merged[id] = page;
      }
      _entries
        ..clear()
        ..addAll(merged);
      _pending.removeWhere((id) => !_entries.containsKey(id));
      _problem = null;
      await _persist();
      await _backUp();
    } catch (e) {
      // Offline or refused: the phone's copy is what there is to show.
      _problem = e;
    }
    return [..._entries.values];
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
    await _open();
    final page = JournalEntry(
      id: _newId(),
      text: text,
      createdAt: createdAt,
      title: title,
      kind: kind,
      style: style,
      pinned: pinned,
    );
    _entries[page.id] = page;
    _pending.add(page.id);
    await _persist();
    await _backUp();
    return page;
  }

  @override
  Future<void> update(JournalEntry entry) async {
    await _open();
    _entries[entry.id] = entry;
    _pending.add(entry.id);
    _removed.remove(entry.id);
    await _persist();
    await _backUp();
  }

  @override
  Future<void> restore(JournalEntry entry) => update(entry);

  @override
  Future<void> remove(String id) async {
    await _open();
    _entries.remove(id);
    _pending.remove(id);
    _removed.add(id);
    await _persist();
    await _backUp();
  }
}
