import 'dart:convert';
import 'dart:io';

import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  final catalogue =
      (jsonDecode(
                File('../../shared/irene/suggestions.json').readAsStringSync(),
              )
              as Map<String, dynamic>)['items']
          as List;

  test('every step Irene may suggest exists in the app', () {
    for (final raw in catalogue) {
      final item = raw as Map<String, dynamic>;
      final id = item['id'] as String;
      final found =
          item['kind'] == 'moment'
              ? momentById(id) != null
              : practiceById(id) != null;
      expect(found, isTrue, reason: '$id (${item['kind']}) is not in the app');
    }
  });

  test('ids are unique and every item has keywords', () {
    final ids = [for (final i in catalogue) (i as Map)['id']];
    expect(ids.toSet(), hasLength(ids.length));
    for (final i in catalogue) {
      expect(((i as Map)['keywords'] as List), isNotEmpty);
    }
  });

  test('a step offered once is remembered and not offered twice', () {
    final archive = IreneArchive();
    final now = DateTime(2026, 12, 13, 22);
    final chat = archive.open(now: now, newId: () => 'c1');
    archive.record(
      chat,
      IreneEntry(id: 'u', role: 'user', text: 'cannot sleep', at: now),
    );
    archive.record(
      chat,
      IreneEntry(
        id: 'a',
        role: 'assistant',
        text: 'Try this.',
        at: now,
        suggest: 'cant_sleep',
      ),
    );
    expect(ireneShownSuggestions(chat), ['cant_sleep']);
    final back = IreneArchive.fromJson(archive.toJson());
    expect(back.byId('c1')!.entries.last.suggest, 'cant_sleep');
    archive.markDeleted(chat, {'a'});
    expect(ireneShownSuggestions(chat), isEmpty);
  });
}
