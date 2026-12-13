import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:path_provider/path_provider.dart';

import '../practices/moment_page.dart' show authUidProvider;

/// Words not yet saved as a page, kept on this phone so a closed app or a
/// dropped call does not lose them.
class WriteDraft {
  const WriteDraft({
    this.answers = const [],
    this.title = '',
    this.to = '',
    this.style,
  });

  /// One text per box (a single one for an open page).
  final List<String> answers;
  final String title;
  final String to;
  final PageStyle? style;

  bool get blank =>
      answers.every((a) => a.trim().isEmpty) &&
      title.trim().isEmpty &&
      to.trim().isEmpty;

  Map<String, Object?> toJson() => {
    'answers': answers,
    'title': title,
    'to': to,
    if (style != null) ...{
      'font': style!.font,
      'size': style!.size,
      'align': style!.align,
      'paper': style!.paper,
      'spacing': style!.spacing,
    },
  };

  factory WriteDraft.fromJson(Map<String, Object?> json) {
    final a = json['answers'];
    return WriteDraft(
      answers: a is List ? [for (final x in a) '$x'] : const [],
      title: '${json['title'] ?? ''}',
      to: '${json['to'] ?? ''}',
      style: json['font'] == null
          ? null
          : PageStyle.from(
              font: json['font'],
              size: json['size'],
              align: json['align'],
              paper: json['paper'],
              spacing: json['spacing'],
            ),
    );
  }
}

/// Where drafts live: one per purpose.
abstract class DraftStore {
  Future<WriteDraft?> load(String kind);

  /// The purposes that have an unsaved draft waiting.
  Future<Set<String>> kinds();
  Future<void> save(String kind, WriteDraft draft);
  Future<void> clear(String kind);
}

/// A file per draft in the app's private folder. Never leaves the phone.
/// Named after the account, so one person's draft is never offered to
/// another who signs in on the same phone.
class FileDraftStore implements DraftStore {
  FileDraftStore(String uid) : _owner = uid.replaceAll(RegExp('[^A-Za-z0-9_-]'), '');

  final String _owner;

  String get _prefix => 'write_draft_${_owner}_';

  Future<File> _file(String kind) async {
    final dir = await getApplicationSupportDirectory();
    final safe = kind.replaceAll(RegExp('[^a-z_]'), '');
    return File('${dir.path}/$_prefix$safe.json');
  }

  @override
  Future<Set<String>> kinds() async {
    final found = <String>{};
    try {
      final dir = await getApplicationSupportDirectory();
      // Take over drafts from before they were kept per account.
      for (final p in writingPurposes) {
        await load(p.id);
      }
      await for (final f in dir.list()) {
        final name = f.uri.pathSegments.last;
        if (name.startsWith(_prefix) && name.endsWith('.json')) {
          final kind = name.substring(_prefix.length, name.length - 5);
          // Only drafts that still hold words count.
          if (await load(kind) != null) found.add(kind);
        }
      }
    } catch (_) {}
    return found;
  }

  /// Drafts written before they were kept per account were named without
  /// the account. The first account to look takes them over, so nothing a
  /// person already wrote is lost.
  Future<void> _adoptOld(String kind, File f) async {
    final dir = await getApplicationSupportDirectory();
    final safe = kind.replaceAll(RegExp('[^a-z_]'), '');
    final old = File('${dir.path}/write_draft_$safe.json');
    if (_owner.isNotEmpty && await old.exists()) await old.rename(f.path);
  }

  @override
  Future<WriteDraft?> load(String kind) async {
    try {
      final f = await _file(kind);
      if (!await f.exists()) {
        await _adoptOld(kind, f);
        if (!await f.exists()) return null;
      }
      final json = jsonDecode(await f.readAsString());
      if (json is! Map<String, Object?>) return null;
      final d = WriteDraft.fromJson(json);
      return d.blank ? null : d;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(String kind, WriteDraft draft) async {
    try {
      final f = await _file(kind);
      if (draft.blank) {
        if (await f.exists()) await f.delete();
        return;
      }
      await f.writeAsString(jsonEncode(draft.toJson()), flush: true);
    } catch (_) {
      // A draft is a courtesy; never interrupt writing for it.
    }
  }

  @override
  Future<void> clear(String kind) async {
    try {
      final f = await _file(kind);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}

/// The signed-in person's drafts. Signed out, nothing is kept.
final draftStoreProvider = Provider<DraftStore>((ref) {
  final uid = ref.watch(authUidProvider.select((v) => v.valueOrNull));
  return FileDraftStore(uid ?? FirebaseAuth.instance.currentUser?.uid ?? '');
});
