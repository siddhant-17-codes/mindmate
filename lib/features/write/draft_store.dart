import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:path_provider/path_provider.dart';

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
  Future<void> save(String kind, WriteDraft draft);
  Future<void> clear(String kind);
}

/// A file per draft in the app's private folder. Never leaves the phone.
class FileDraftStore implements DraftStore {
  Future<File> _file(String kind) async {
    final dir = await getApplicationSupportDirectory();
    final safe = kind.replaceAll(RegExp('[^a-z_]'), '');
    return File('${dir.path}/write_draft_$safe.json');
  }

  @override
  Future<WriteDraft?> load(String kind) async {
    try {
      final f = await _file(kind);
      if (!await f.exists()) return null;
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

final draftStoreProvider = Provider<DraftStore>((ref) => FileDraftStore());
