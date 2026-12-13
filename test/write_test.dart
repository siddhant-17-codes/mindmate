import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/practices/moment_page.dart';
import 'package:mindmate/features/practices/music_widgets.dart';
import 'package:mindmate/features/practices/practices_page.dart';
import 'package:mindmate/features/write/draft_store.dart';
import 'package:mindmate/features/write/pages_library_page.dart';
import 'package:mindmate/features/write/share_card.dart';
import 'package:mindmate/features/write/write_home_page.dart';
import 'package:mindmate/widgets/help_card.dart';
import 'package:mindmate_core/mindmate_core.dart';

import 'fakes.dart';

class _Theme implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

class _Store implements CheckinStore {
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value(const []);
  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {}
}

class _Phone implements JournalLocalCopy {
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String value) async => text = value;
}

class _Drafts implements DraftStore {
  final map = <String, WriteDraft>{};

  @override
  Future<Set<String>> kinds() async => map.keys.toSet();

  @override
  Future<WriteDraft?> load(String kind) async => map[kind];
  @override
  Future<void> save(String kind, WriteDraft draft) async {
    if (draft.blank) {
      map.remove(kind);
    } else {
      map[kind] = draft;
    }
  }

  @override
  Future<void> clear(String kind) async => map.remove(kind);
}

final _now = DateTime(2026, 12, 12, 15, 0);

void main() {
  late FakeJournal journal;
  late FakeSessions sessions;
  late FakeAudio audio;
  late _Drafts drafts;

  setUp(() {
    journal = FakeJournal();
    sessions = FakeSessions();
    audio = FakeAudio();
    drafts = _Drafts();
  });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    SafetyRules? rules,
    JournalBook? book,
    List<Override> extra = const [],
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme()),
          checkinStoreProvider.overrideWithValue(_Store()),
          draftStoreProvider.overrideWithValue(drafts),
          ...dataOverrides(
            now: _now,
            sessions: sessions,
            audio: audio,
            journal: journal,
          ),
          if (rules != null)
            journalBookProvider.overrideWithValue(
              JournalBook(journal, rules: rules),
            ),
          if (book != null) journalBookProvider.overrideWithValue(book),
          ...extra,
        ],
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> openPurpose(WidgetTester tester, String id) async {
    await show(tester, WriteHomePage(now: _now));
    await tapVisible(tester, find.byKey(Key('purpose-$id')));
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('write-save')));
    await tester.pumpAndSettle();
  }

  group('Write it down home', () {
    testWidgets('shows every purpose in equal tiles, a spark and the note', (
      tester,
    ) async {
      await show(tester, WriteHomePage(now: _now));
      expect(find.text('Write it down'), findsOneWidget);
      final sizes = <Size>{};
      for (final p in writingPurposes) {
        final tile = find.byKey(Key('purpose-${p.id}'));
        expect(tile, findsOneWidget, reason: p.id);
        sizes.add(tester.getSize(tile));
      }
      expect(sizes, hasLength(1), reason: 'every tile has the same size');
      expect(
        tester.widget<Text>(find.byKey(const Key('spark-text'))).data,
        sparkForDay(_now),
      );
      expect(find.byKey(const Key('privacy-note')), findsOneWidget);
      expect(find.text('Nothing here yet.'), findsOneWidget);
    });

    testWidgets('another spark changes the prompt', (tester) async {
      await show(tester, WriteHomePage(now: _now));
      final before = tester
          .widget<Text>(find.byKey(const Key('spark-text')))
          .data;
      await tapVisible(tester, find.byKey(const Key('spark-another')));
      final after = tester
          .widget<Text>(find.byKey(const Key('spark-text')))
          .data;
      expect(after, isNot(before));
      expect(writingSparks, contains(after));
    });

    testWidgets('write about a spark shows it over the page', (tester) async {
      await show(tester, WriteHomePage(now: _now));
      await tapVisible(tester, find.byKey(const Key('spark-write')));
      expect(find.text(sparkForDay(_now)), findsOneWidget);
      expect(find.byKey(const Key('write-body')), findsOneWidget);
    });

    testWidgets('opens from the Practices tab', (tester) async {
      await show(tester, PracticesPage(now: _now));
      await tapVisible(tester, find.text('Write it down'));
      expect(find.byType(WriteHomePage), findsOneWidget);
    });
  });

  group('Writing a page', () {
    testWidgets('a free page is saved with its title, then asks how you feel', (
      tester,
    ) async {
      await openPurpose(tester, 'free');
      await tester.enterText(find.byKey(const Key('write-body')), 'a hard day');
      await tester.enterText(find.byKey(const Key('write-title')), 'Monday');
      expect(find.text('3 words'), findsOneWidget);
      await save(tester);

      final e = journal.entries.single;
      expect(e.text, 'a hard day');
      expect(e.title, 'Monday');
      expect(e.kind, 'free');
      expect(find.text('Well done.'), findsOneWidget);
      await tester.tap(find.text('Better'));
      await tester.pumpAndSettle();
      expect(sessions.added.single.tool, 'journal');
      expect(sessions.added.single.change, 1);
      expect(find.byKey(const Key('write-body')), findsNothing);
      expect(find.text('1 page'), findsOneWidget);
    });

    testWidgets('an empty page is not saved', (tester) async {
      await openPurpose(tester, 'free');
      await save(tester);
      expect(find.text('Write something first.'), findsOneWidget);
      expect(journal.entries, isEmpty);
      expect(find.byKey(const Key('write-body')), findsOneWidget);
    });

    testWidgets('a worry template becomes one page with headings', (
      tester,
    ) async {
      await openPurpose(tester, 'reframe');
      await tester.enterText(find.byKey(const Key('write-box-0')), 'exams');
      await tester.enterText(
        find.byKey(const Key('write-box-3')),
        'I would tell a friend to rest',
      );
      await save(tester);
      final e = journal.entries.single;
      expect(
        e.text,
        'The worry\nexams\n\nAnother way to see it\nI would tell a friend to rest',
      );
      expect(e.title, 'Worry to reframe');
      expect(e.kind, 'reframe');
    });

    testWidgets('an unsent letter asks who it is to', (tester) async {
      await openPurpose(tester, 'letter');
      await tester.enterText(find.byKey(const Key('write-to')), 'Maa');
      await tester.enterText(find.byKey(const Key('write-body')), 'I am sorry');
      await save(tester);
      expect(journal.entries.single.title, 'Unsent letter to Maa');
      expect(journal.entries.single.kind, 'letter');
    });

    testWidgets('a poem starts centred in the poem font', (tester) async {
      await openPurpose(tester, 'poem');
      await tester.enterText(find.byKey(const Key('write-body')), 'moon\nrise');
      await save(tester);
      final style = journal.entries.single.style;
      expect(style.font, 'poem');
      expect(style.align, 'center');
    });

    testWidgets('the look is chosen for the whole page', (tester) async {
      await openPurpose(tester, 'free');
      await tester.tap(find.byKey(const Key('write-look')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('look-font-hand')));
      await tester.tap(find.byKey(const Key('look-paper-parchment')));
      await tester.tap(find.byKey(const Key('look-center')));
      await tester.tap(find.byKey(const Key('look-space-2')));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('look-font-hand')), findsNothing);

      await tester.enterText(find.byKey(const Key('write-body')), 'hello');
      await save(tester);
      final s = journal.entries.single.style;
      expect(
        (s.font, s.paper, s.align, s.spacing),
        ('hand', 'parchment', 'center', 2),
      );
    });

    testWidgets('a crisis phrase saves the page and shows help', (
      tester,
    ) async {
      await show(
        tester,
        WriteHomePage(now: _now),
        rules: SafetyRules(
          crisis: const ['want to die'],
          elevated: const [],
          negated: const [],
          idioms: const [],
        ),
      );
      await tapVisible(tester, find.byKey(const Key('purpose-free')));
      await tester.enterText(
        find.byKey(const Key('write-body')),
        'I want to die',
      );
      await save(tester);
      expect(journal.entries, hasLength(1));
      expect(find.byType(HelpCard), findsOneWidget);
      expect(find.textContaining('Your page is saved'), findsOneWidget);
      // No mood question after help.
      expect(find.text('Well done.'), findsNothing);
    });
  });

  group('Drafts', () {
    testWidgets('words are kept and picked up again', (tester) async {
      await openPurpose(tester, 'free');
      await tester.enterText(
        find.byKey(const Key('write-body')),
        'half a thought',
      );
      await tester.pump(const Duration(seconds: 2));
      expect(drafts.map['free']!.answers.first, 'half a thought');

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('purpose-free')));
      final body = tester.widget<TextField>(find.byKey(const Key('write-body')));
      expect(body.controller!.text, 'half a thought');
      expect(find.text('Picked up where you left off.'), findsOneWidget);
    });

    testWidgets('a saved page clears its draft', (tester) async {
      await openPurpose(tester, 'free');
      await tester.enterText(find.byKey(const Key('write-body')), 'done');
      await tester.pump(const Duration(seconds: 2));
      expect(drafts.map, contains('free'));
      await save(tester);
      expect(drafts.map, isEmpty);
    });
  });

  group('Sprint', () {
    testWidgets('counts down, nudges and ends', (tester) async {
      await openPurpose(tester, 'dump');
      await tester.tap(find.byKey(const Key('write-sprint')));
      await tester.pump();
      expect(
        find.textContaining('5:00 left'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('4:59 left'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      expect(find.textContaining('Keep your hand moving'), findsOneWidget);
      await tester.pump(const Duration(minutes: 5));
      expect(find.textContaining('Finish your line'), findsOneWidget);
    });
  });

  group('Your pages', () {
    final today = JournalEntry(
      id: 'a',
      text: 'Moonlit lines',
      createdAt: DateTime(2026, 12, 12, 9, 30),
      kind: 'poem',
      style: const PageStyle(font: 'poem', align: 'center'),
    );
    final yesterday = JournalEntry(
      id: 'b',
      text: 'Worried about exams',
      createdAt: DateTime(2026, 12, 11, 20),
      kind: 'reframe',
    );
    final old = JournalEntry(
      id: 'c',
      text: 'Old note',
      title: 'Kept',
      createdAt: DateTime(2026, 12, 1, 8),
      pinned: true,
    );

    setUp(() => journal = FakeJournal([today, yesterday, old]));

    testWidgets('pinned first, then by day', (tester) async {
      await show(tester, PagesLibraryPage(now: _now));
      expect(find.text('Pinned'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      final order = ['Kept', 'Moonlit lines', 'Worried about exams'];
      final tops = [
        for (final t in order) tester.getTopLeft(find.text(t).first).dy,
      ];
      expect(tops, [...tops]..sort());
    });

    testWidgets('search and purpose filter', (tester) async {
      await show(tester, PagesLibraryPage(now: _now));
      await tester.enterText(find.byKey(const Key('pages-search')), 'exams');
      await tester.pumpAndSettle();
      expect(find.text('Worried about exams'), findsOneWidget);
      expect(find.text('Moonlit lines'), findsNothing);

      await tester.enterText(find.byKey(const Key('pages-search')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Nothing matches.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('pages-search')), '');
      await tester.pumpAndSettle();
      // The chips scroll sideways; this one starts off screen.
      final chip = find.widgetWithText(ChoiceChip, 'Poem or shayari');
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.text('Moonlit lines'), findsOneWidget);
      expect(find.text('Old note'), findsNothing);
    });

    testWidgets('pin, then delete with undo', (tester) async {
      await show(tester, PagesLibraryPage(now: _now));
      await tester.tap(find.byKey(const Key('page-menu-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pin to top'));
      await tester.pumpAndSettle();
      expect(journal.entries.firstWhere((e) => e.id == 'a').pinned, isTrue);

      await tester.tap(find.byKey(const Key('page-menu-b')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this page?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('delete-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Worried about exams'), findsNothing);
      expect(find.text('Page deleted.'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Worried about exams'), findsOneWidget);
    });

    testWidgets('a page opens to read and edit', (tester) async {
      await show(tester, PagesLibraryPage(now: _now));
      await tester.tap(find.text('Moonlit lines'));
      await tester.pumpAndSettle();
      final body = tester.widget<TextField>(find.byKey(const Key('write-body')));
      expect(body.controller!.text, 'Moonlit lines');

      await tester.enterText(
        find.byKey(const Key('write-body')),
        'Moonlit lines, changed',
      );
      await save(tester);
      final e = journal.entries.firstWhere((e) => e.id == 'a');
      expect(e.text, 'Moonlit lines, changed');
      expect(e.updatedAt, isNotNull);
      // Editing does not ask how you feel again.
      expect(find.text('Well done.'), findsNothing);
      expect(find.byKey(const Key('write-body')), findsNothing);
    });

    testWidgets('leaving a changed page asks first', (tester) async {
      await show(tester, PagesLibraryPage(now: _now));
      await tester.tap(find.text('Moonlit lines'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('write-body')), 'other');
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsOneWidget);
      await tester.tap(find.text('Keep writing'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('write-body')), findsOneWidget);
      expect(journal.entries.firstWhere((e) => e.id == 'a').text, 'Moonlit lines');
    });

    testWidgets('an empty library says so', (tester) async {
      journal = FakeJournal();
      await show(tester, PagesLibraryPage(now: _now));
      expect(find.text('No pages yet.'), findsOneWidget);
    });
  });

  group('Share card', () {
    testWidgets('shows the words in the page paper', (tester) async {
      final e = JournalEntry(
        id: 'x',
        text: 'a line of poem',
        title: 'Night',
        createdAt: _now,
        style: const PageStyle(font: 'poem', paper: 'parchment'),
      );
      await show(tester, Scaffold(body: SingleChildScrollView(child: PageCard(entry: e))));
      expect(find.text('a line of poem'), findsOneWidget);
      expect(find.text('Night'), findsOneWidget);
      expect(find.text('MindMate'), findsOneWidget);
    });
  });

  group('Music carousel', () {
    testWidgets('the middle track is whole, tap a side one to bring it in', (
      tester,
    ) async {
      await show(tester, PracticesPage(now: _now));
      final carousel = find.byKey(const Key('music-carousel'));
      await tester.ensureVisible(carousel);
      await tester.pumpAndSettle();
      expect(find.text(tracks[0].title), findsOneWidget);
      expect(find.text(tracks[1].title), findsOneWidget);

      // A side tile is half hidden: tap the half that shows. It moves to
      // the middle first, and does not play yet.
      final side = find.byWidgetPredicate(
        (w) => w is CoverArt && w.track.id == tracks[1].id,
      );
      await tester.tapAt(tester.getTopLeft(side) + const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(audio.calls.where((c) => c.startsWith('music')), isEmpty);

      // Now it is in the middle: one more tap plays it.
      await tester.tap(find.text(tracks[1].title));
      await tester.pumpAndSettle();
      expect(audio.calls.last, 'music music/${tracks[1].id}.m4a');
      expect(find.byType(NowPlayingPage), findsOneWidget);
    });

    testWidgets('it loops backwards past the first track', (tester) async {
      await show(tester, PracticesPage(now: _now));
      final carousel = find.byKey(const Key('music-carousel'));
      await tester.ensureVisible(carousel);
      await tester.pumpAndSettle();
      final width = tester.getSize(carousel).width;
      await tester.drag(carousel, Offset(width / 2, 0));
      await tester.pumpAndSettle();
      // The last track is now the middle one, with the first beside it.
      final last = find.text(tracks.last.title);
      expect(last, findsOneWidget);
      final mid = tester.getCenter(carousel).dx;
      expect((tester.getCenter(last).dx - mid).abs(), lessThan(40));
    });
  });
  group('Saving and managing pages', () {
    final poem = JournalEntry(
      id: 'a',
      text: 'Moonlit lines',
      createdAt: DateTime(2026, 12, 12, 9, 30),
      kind: 'poem',
    );
    final worry = JournalEntry(
      id: 'b',
      text: 'Worried about exams',
      createdAt: DateTime(2026, 12, 11, 20),
      kind: 'reframe',
    );

    testWidgets('each page shows the kind of writing it came from', (
      tester,
    ) async {
      journal = FakeJournal([poem, worry]);
      await show(tester, PagesLibraryPage(now: _now));
      expect(
        tester.widget<Text>(find.byKey(const Key('page-source-a'))).data,
        purposeById('poem').title,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('page-source-b'))).data,
        purposeById('reframe').title,
      );
    });

    testWidgets('a page can be deleted from inside it', (tester) async {
      journal = FakeJournal([poem, worry]);
      await show(tester, PagesLibraryPage(now: _now));
      await tester.tap(find.text('Moonlit lines'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('write-body')), findsOneWidget);

      await tester.tap(find.byKey(const Key('page-menu-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      // Asked first; keeping it changes nothing.
      await tester.tap(find.byKey(const Key('delete-keep')));
      await tester.pumpAndSettle();
      expect(journal.entries.map((e) => e.id), contains('a'));

      await tester.tap(find.byKey(const Key('page-menu-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('delete-confirm')));
      await tester.pumpAndSettle();

      expect(journal.entries.map((e) => e.id), ['b']);
      expect(find.byKey(const Key('write-body')), findsNothing);
      expect(find.text('Moonlit lines'), findsNothing);
      expect(find.text('Page deleted.'), findsOneWidget);
    });

    testWidgets('the recent pages on the home page have the menu too', (
      tester,
    ) async {
      journal = FakeJournal([poem, worry]);
      await show(tester, WriteHomePage(now: _now));
      await tapVisible(tester, find.byKey(const Key('page-menu-b')));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('delete-confirm')));
      await tester.pumpAndSettle();
      expect(journal.entries.map((e) => e.id), ['a']);
      expect(find.text('1 page'), findsOneWidget);
    });

    testWidgets('a draft is marked on its tile and can be cleared', (
      tester,
    ) async {
      drafts.map['poem'] = const WriteDraft(answers: ['half a verse']);
      await show(tester, WriteHomePage(now: _now));
      await tester.ensureVisible(find.byKey(const Key('purpose-poem')));
      expect(find.byKey(const Key('draft-poem')), findsOneWidget);
      expect(find.byKey(const Key('draft-free')), findsNothing);

      await tapVisible(tester, find.byKey(const Key('purpose-poem')));
      expect(find.text('Picked up where you left off.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('write-fresh')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fresh-clear')));
      await tester.pumpAndSettle();

      final body = tester.widget<TextField>(find.byKey(const Key('write-body')));
      expect(body.controller!.text, isEmpty);
      expect(find.text('Picked up where you left off.'), findsNothing);
      expect(drafts.map, isEmpty);
    });

    testWidgets('a refused backup keeps the page and retries on its own', (
      tester,
    ) async {
      final remote = FakeJournal()..failWith = StateError('refused');
      final book = JournalBook(SyncedJournalStore(remote, _Phone()));
      await show(tester, WriteHomePage(now: _now), book: book);
      await tapVisible(tester, find.byKey(const Key('purpose-free')));
      await tester.enterText(find.byKey(const Key('write-body')), 'a long day');
      await save(tester);
      // The page is saved even though the server said no.
      expect(find.text('Well done.'), findsOneWidget);
      await tester.tap(find.text('Better'));
      await tester.pumpAndSettle();

      expect(book.entries.single.text, 'a long day');
      expect(find.text('1 page'), findsOneWidget);
      // Nothing alarming on the page; the card says where it stands.
      expect(find.text('Try again'), findsNothing);
      await tapVisible(tester, find.byKey(const Key('privacy-note')));
      expect(find.byKey(const Key('privacy-waiting')), findsOneWidget);
      await tester.tap(find.byKey(const Key('privacy-close')));
      await tester.pumpAndSettle();

      // The server accepts again: the next quiet retry sends the page.
      remote.failWith = null;
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      expect(remote.entries.single.text, 'a long day');
      expect(book.unsynced, 0);
      await tapVisible(tester, find.byKey(const Key('privacy-note')));
      expect(find.byKey(const Key('privacy-waiting')), findsNothing);
    });

    testWidgets('a journal that arrives after the screen still shows its pages', (
      tester,
    ) async {
      final current = StateProvider<JournalBook?>(
        (ref) => JournalBook(FakeJournal([])),
      );
      await show(
        tester,
        WriteHomePage(now: _now),
        extra: [journalBookProvider.overrideWith((ref) => ref.watch(current))],
      );
      expect(find.text('Nothing here yet.'), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(WriteHomePage)),
      );
      container.read(current.notifier).state = JournalBook(
        FakeJournal([poem]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Moonlit lines'), findsOneWidget);
      expect(find.text('1 page'), findsOneWidget);
    });

    testWidgets('the privacy note is short and opens the full story', (
      tester,
    ) async {
      await show(tester, WriteHomePage(now: _now));
      await tapVisible(tester, find.byKey(const Key('privacy-note')));
      expect(find.text('How your pages are kept'), findsOneWidget);
      expect(find.textContaining('not end-to-end encrypted'), findsOneWidget);
      await tester.tap(find.byKey(const Key('privacy-close')));
      await tester.pumpAndSettle();
      expect(find.text('How your pages are kept'), findsNothing);
    });
  });
}
