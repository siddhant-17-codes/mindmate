import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime(2026, 12, 13, 20, 30);
  var n = 0;
  String newId() => 'c${n++}';
  IreneEntry entry(String role, String text, DateTime at) =>
      IreneEntry(id: 'm${n++}', role: role, text: text, at: at);

  group('IreneArchive', () {
    test('the dock opens the same conversation until Start fresh', () {
      final archive = IreneArchive();
      final first = archive.open(now: now, newId: newId);
      expect(archive.conversations, isEmpty, reason: 'kept only once used');
      archive.record(first, entry('user', 'hi', now));
      expect(archive.currentId, first.id);
      expect(archive.open(now: now, newId: newId), same(first));

      archive.startFresh();
      final second = archive.open(now: now, newId: newId);
      expect(second.id, isNot(first.id));
      expect(archive.past(exceptId: second.id).map((c) => c.id), [first.id]);
    });

    test('talking in a past conversation makes it the ongoing one', () {
      final archive = IreneArchive();
      final a = archive.open(now: now, newId: newId);
      archive.record(a, entry('user', 'a', now));
      archive.startFresh();
      final b = archive.open(now: now, newId: newId);
      archive.record(b, entry('user', 'b', now));
      final again = archive.open(id: a.id, now: now, newId: newId);
      archive.record(again, entry('user', 'back to a', now));
      expect(archive.currentId, a.id);
      expect(archive.conversations.first.id, a.id);
    });

    test(
      'a page conversation is its own and never becomes the ongoing one',
      () {
        final archive = IreneArchive();
        final ongoing = archive.open(now: now, newId: newId);
        archive.record(ongoing, entry('user', 'hello', now));
        final page = archive.open(
          topicTitle: 'Diary',
          topicText: 'Today I felt…',
          now: now,
          newId: newId,
        );
        archive.record(page, entry('user', 'about my page', now));
        expect(archive.currentId, ongoing.id);
        expect(
          archive.open(topicText: 'Today I felt…', now: now, newId: newId),
          same(page),
        );
        expect(archive.open(now: now, newId: newId), same(ongoing));
      },
    );

    test('removing and clearing', () {
      final archive = IreneArchive();
      final a = archive.open(now: now, newId: newId);
      archive.record(a, entry('user', 'a', now));
      archive.remove(a.id);
      expect(archive.conversations, isEmpty);
      expect(archive.currentId, isNull);
      archive.record(
        archive.open(now: now, newId: newId),
        entry('user', 'b', now),
      );
      archive.clear();
      expect(archive.conversations, isEmpty);
    });

    test('old messages and conversations are dropped past the limits', () {
      final archive = IreneArchive();
      final a = archive.open(now: now, newId: newId);
      for (var i = 0; i < IreneArchive.maxEntries + 5; i++) {
        archive.record(a, entry('user', '$i', now));
      }
      expect(a.entries.length, IreneArchive.maxEntries);
      expect(a.entries.first.text, '5');
      for (var i = 0; i < IreneArchive.maxConversations + 3; i++) {
        archive.startFresh();
        archive.record(
          archive.open(now: now, newId: newId),
          entry('user', 'x', now),
        );
      }
      expect(archive.conversations.length, IreneArchive.maxConversations);
    });

    test('survives a round trip through JSON, and bad data is skipped', () {
      final archive = IreneArchive();
      final a = archive.open(
        topicTitle: 'T',
        topicText: 'page',
        now: now,
        newId: newId,
      );
      archive.record(
        a,
        IreneEntry(
          id: 'x',
          role: 'assistant',
          text: 'hey',
          at: now,
          risk: RiskLevel.elevated,
        ),
      );
      final b = archive.open(now: now, newId: newId);
      archive.record(
        b,
        entry('user', 'b', now.add(const Duration(minutes: 1))),
      );
      final json = archive.toJson();
      (json['conversations'] as List).add({'nonsense': true});
      final back = IreneArchive.fromJson(json);
      expect(back.currentId, b.id);
      expect(back.conversations.map((c) => c.id), [b.id, a.id]);
      final page = back.byId(a.id)!;
      expect(page.topicTitle, 'T');
      expect(page.entries.single.risk, RiskLevel.elevated);
      expect(IreneArchive.fromJson('garbage').conversations, isEmpty);
    });

    test('the preview is the first thing the person said, on one line', () {
      final c = IreneConversation(id: 'p', startedAt: now);
      c.entries
        ..add(entry('assistant', 'Welcome', now))
        ..add(entry('user', 'I had\na rough   day', now));
      expect(c.preview, 'I had a rough day');
    });
  });

  group('what Irene is shown', () {
    test('recent messages only, starting with the person', () {
      final c = IreneConversation(id: 'w', startedAt: now);
      c.entries
        ..add(entry('user', 'last week', now.subtract(const Duration(days: 7))))
        ..add(
          entry(
            'assistant',
            'old reply',
            now.subtract(const Duration(hours: 30)),
          ),
        )
        ..add(
          entry('user', 'yesterday', now.subtract(const Duration(hours: 20))),
        )
        ..add(
          entry('assistant', 'reply', now.subtract(const Duration(hours: 20))),
        )
        ..add(entry('user', 'now', now));
      expect(ireneContextEntries(c, now).map((e) => e.text), [
        'yesterday',
        'reply',
        'now',
      ]);
    });

    test('at most maxTurns messages', () {
      final c = IreneConversation(id: 'm', startedAt: now);
      for (var i = 0; i < 30; i++) {
        c.entries.add(entry(i.isEven ? 'user' : 'assistant', '$i', now));
      }
      final shown = ireneContextEntries(c, now, maxTurns: 6);
      expect(shown.length, lessThanOrEqualTo(6));
      expect(shown.first.isUser, isTrue);
      expect(shown.last.text, '29');
    });

    test('a return after six hours or more is noticed', () {
      final c = IreneConversation(id: 'r', startedAt: now);
      expect(ireneReturningHours(c, now), isNull);
      c.entries.add(entry('user', 'x', now.subtract(const Duration(hours: 2))));
      expect(ireneReturningHours(c, now), isNull);
      c.entries.add(entry('user', 'y', now.subtract(const Duration(hours: 9))));
      expect(ireneReturningHours(c, now), 9);
    });
  });

  group('labels', () {
    test('removing messages keeps the conversation and its order', () {
      final archive = IreneArchive();
      final now = DateTime(2026, 12, 13, 20);
      final chat = archive.open(now: now, newId: () => 'c1');
      for (var i = 0; i < 4; i++) {
        archive.record(
          chat,
          IreneEntry(
            id: 'm$i',
            role: i.isEven ? 'user' : 'assistant',
            text: 'message $i',
            at: now.add(Duration(minutes: i)),
          ),
        );
      }
      expect(archive.removeEntries(chat, {'m1', 'zzz'}), ['m1']);
      expect(chat.entries.map((e) => e.id), ['m0', 'm2', 'm3']);
      expect(chat.updatedAt, now.add(const Duration(minutes: 3)));
      expect(archive.removeEntries(chat, {'m0', 'm2', 'm3'}), hasLength(3));
      expect(chat.isEmpty, isTrue);
      expect(archive.byId('c1'), same(chat));
      expect(archive.past(), isEmpty);
    });

    test('a deleted message leaves a marker and no words', () {
      final archive = IreneArchive();
      final now = DateTime(2026, 12, 13, 20);
      final chat = archive.open(now: now, newId: () => 'c1');
      for (var i = 0; i < 3; i++) {
        archive.record(
          chat,
          IreneEntry(
            id: 'm$i',
            role: i.isEven ? 'user' : 'assistant',
            text: 'message $i',
            at: now.add(Duration(minutes: i)),
          ),
        );
      }
      expect(archive.markDeleted(chat, {'m0', 'zzz'}), ['m0']);
      expect(archive.markDeleted(chat, {'m0'}), isEmpty);
      expect(chat.entries.map((e) => e.id), ['m0', 'm1', 'm2']);
      expect(chat.entries.first.deleted, isTrue);
      expect(chat.entries.first.text, '');
      expect(chat.preview, 'message 2');
      // Irene is shown neither the marker nor anything before the next
      // thing the person said.
      expect(
        ireneContextEntries(
          chat,
          now.add(const Duration(minutes: 5)),
        ).map((e) => e.id),
        ['m2'],
      );
      // It survives being saved and read back.
      final back = IreneArchive.fromJson(archive.toJson());
      expect(back.byId('c1')!.entries.first.deleted, isTrue);
      archive.markDeleted(chat, {'m1', 'm2'});
      expect(chat.isEmpty, isTrue);
      expect(archive.past(), isEmpty);
    });

    test('day dividers carry the date', () {
      final today = DateTime(2026, 12, 13);
      expect(
        ireneDayLabel(DateTime(2026, 12, 13, 23), today),
        'Today · 13 Dec',
      );
      expect(
        ireneDayLabel(DateTime(2026, 12, 12, 1), today),
        'Yesterday · 12 Dec',
      );
      expect(ireneDayLabel(DateTime(2026, 12, 9), today), 'Wednesday · 9 Dec');
      expect(ireneDayLabel(DateTime(2026, 12, 1), today), 'Tue, 1 Dec');
      expect(ireneDayLabel(DateTime(2025, 12, 1), today), 'Mon, 1 Dec 2025');
    });

    test('dates and stamps', () {
      final today = DateTime(2026, 12, 13);
      expect(ireneDate(DateTime(2026, 3, 4), today), '4 Mar');
      expect(ireneDate(DateTime(2025, 3, 4), today), '4 Mar 2025');
      expect(
        ireneWhen(DateTime(2026, 12, 13, 20, 22), today),
        'Today, 13 Dec · 8:22 pm',
      );
      expect(
        ireneWhen(DateTime(2026, 12, 12, 9, 5), today),
        'Yesterday, 12 Dec · 9:05 am',
      );
      expect(
        ireneWhen(DateTime(2026, 12, 9, 12, 0), today),
        'Wed, 9 Dec · 12:00 pm',
      );
      expect(
        ireneWhen(DateTime(2025, 12, 9, 12, 0), today),
        'Tue, 9 Dec 2025 · 12:00 pm',
      );
      expect(
        ireneStamp(DateTime(2026, 12, 9, 20, 22), today),
        '9 Dec, 8:22 pm',
      );
    });

    test('clock times', () {
      expect(ireneClock(DateTime(2026, 1, 1, 0, 5)), '12:05 am');
      expect(ireneClock(DateTime(2026, 1, 1, 20, 22)), '8:22 pm');
      expect(ireneClock(DateTime(2026, 1, 1, 12)), '12:00 pm');
    });
  });
}
