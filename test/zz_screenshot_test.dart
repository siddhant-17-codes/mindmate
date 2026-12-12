// Temporary: renders the writing screens at the Redmi 10A's size with the
// real fonts and prints them as base64 PNG for checking from the CI log.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/practices/practices_page.dart';
import 'package:mindmate/features/write/draft_store.dart';
import 'package:mindmate/features/write/pages_library_page.dart';
import 'package:mindmate/features/write/share_card.dart';
import 'package:mindmate/features/write/write_editor_page.dart';
import 'package:mindmate/features/write/write_home_page.dart';
import 'package:mindmate_core/mindmate_core.dart';

import 'fakes.dart';

class _Theme implements ThemeModeStore {
  _Theme(this.value);
  String? value;
  @override
  String? read() => value;
  @override
  void write(String v) => value = v;
}

class _Store implements CheckinStore {
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value(const []);
  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {}
}

class _Drafts implements DraftStore {
  @override
  Future<WriteDraft?> load(String kind) async => null;
  @override
  Future<void> save(String kind, WriteDraft draft) async {}
  @override
  Future<void> clear(String kind) async {}
}

final _now = DateTime(2026, 12, 13, 15, 40);

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final file = File(f);
    if (!file.existsSync()) return;
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _font('PlusJakartaSans', [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'])
        'fonts/PlusJakartaSans-$w.ttf',
    ]);
    await _font('Fraunces', ['fonts/Fraunces-Regular.ttf']);
    await _font('Caveat', ['fonts/Caveat-Regular.ttf']);
    await _font('Kalam', ['fonts/Kalam-Regular.ttf']);
    await _font('SpecialElite', ['fonts/SpecialElite-Regular.ttf']);
    await _font('CormorantGaramond', ['fonts/CormorantGaramond-MediumItalic.ttf']);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      await _font('MaterialIcons', [
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
    }
  });

  final pages = [
    JournalEntry(
      id: 'a',
      text: 'Moon on the water\nI count what I carry\nand set one thing down',
      title: 'Tonight',
      createdAt: DateTime(2026, 12, 13, 9, 12),
      kind: 'poem',
      style: const PageStyle(font: 'poem', align: 'center', spacing: 2, size: 2),
      pinned: true,
    ),
    JournalEntry(
      id: 'b',
      text: 'The worry\nI will fail the viva.\n\nAnother way to see it\nI have prepared for months.',
      title: 'Worry to reframe',
      createdAt: DateTime(2026, 12, 13, 8, 30),
      kind: 'reframe',
    ),
    JournalEntry(
      id: 'c',
      text: 'आज का दिन भारी था, पर शाम को चाय अच्छी लगी।',
      createdAt: DateTime(2026, 12, 12, 21, 5),
      kind: 'free',
      style: const PageStyle(font: 'hindi', paper: 'parchment'),
    ),
    JournalEntry(
      id: 'd',
      text: 'Dear Maa,\nI never said thank you for the tiffin.',
      title: 'Unsent letter to Maa',
      createdAt: DateTime(2026, 12, 10, 22, 0),
      kind: 'letter',
      style: const PageStyle(font: 'hand', paper: 'moon', size: 2),
    ),
  ];

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget page, {
    String theme = 'night',
    Future<void> Function()? before,
    double height = 1600,
  }) async {
    tester.view.physicalSize = Size(720, height);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme(theme)),
          checkinStoreProvider.overrideWithValue(_Store()),
          draftStoreProvider.overrideWithValue(_Drafts()),
          firstNameProvider.overrideWith((ref) => Stream.value('Siddhant')),
          ...dataOverrides(now: _now, journal: FakeJournal(pages)),
        ],
        child: RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'PlusJakartaSans'),
            home: page,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (before != null) {
      await before();
      await tester.pumpAndSettle();
    }
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    final b64 = base64Encode(bytes!);
    // ignore: avoid_print
    print('SHOT-BEGIN $name');
    for (var i = 0; i < b64.length; i += 900) {
      // ignore: avoid_print
      print('SHOT $name ${b64.substring(i, i + 900 > b64.length ? b64.length : i + 900)}');
    }
    // ignore: avoid_print
    print('SHOT-END $name');
  }

  testWidgets('shot home night', (t) => shoot(t, 'home_night', WriteHomePage(now: _now), height: 2400));
  testWidgets('shot home day', (t) => shoot(t, 'home_day', WriteHomePage(now: _now), theme: 'day', height: 2400));
  testWidgets(
    'shot editor free',
    (t) => shoot(t, 'ed_free', WriteEditorPage(purpose: purposeById('free'), spark: sparkForDay(_now)),
        before: () async {
      await t.enterText(find.byKey(const Key('write-title')), 'Sunday');
      await t.enterText(find.byKey(const Key('write-body')),
          'I kept the window open all afternoon and listened to the street. It felt like the first slow hour in weeks.');
    }),
  );
  testWidgets(
    'shot editor reframe',
    (t) => shoot(t, 'ed_reframe', WriteEditorPage(purpose: purposeById('reframe')), height: 1800,
        before: () async {
      await t.enterText(find.byKey(const Key('write-box-0')), 'I will fail the viva.');
      await t.enterText(find.byKey(const Key('write-box-1')), 'Everyone will see I do not belong.');
    }),
  );
  testWidgets(
    'shot editor poem',
    (t) => shoot(t, 'ed_poem', WriteEditorPage(purpose: purposeById('poem')), before: () async {
      await t.enterText(find.byKey(const Key('write-title')), 'Tonight');
      await t.enterText(find.byKey(const Key('write-body')),
          'Moon on the water\nI count what I carry\nand set one thing down');
    }),
  );
  testWidgets(
    'shot editor letter hand',
    (t) => shoot(t, 'ed_letter', WriteEditorPage(entry: pages[3]), theme: 'night'),
  );
  testWidgets(
    'shot editor hindi',
    (t) => shoot(t, 'ed_hindi', WriteEditorPage(entry: pages[2])),
  );
  testWidgets(
    'shot look sheet',
    (t) => shoot(t, 'look', WriteEditorPage(purpose: purposeById('free')), before: () async {
      await t.enterText(find.byKey(const Key('write-body')), 'Some words on the page.');
      await t.tap(find.byKey(const Key('write-look')));
    }),
  );
  testWidgets(
    'shot sprint',
    (t) => shoot(t, 'sprint', WriteEditorPage(purpose: purposeById('dump')), before: () async {
      await t.tap(find.byKey(const Key('write-sprint')));
      await t.pump(const Duration(seconds: 8));
    }),
  );
  testWidgets('shot library night', (t) => shoot(t, 'library', PagesLibraryPage(now: _now), height: 2000));
  testWidgets('shot library day', (t) => shoot(t, 'library_day', PagesLibraryPage(now: _now), theme: 'day', height: 2000));
  testWidgets(
    'shot share card',
    (t) => shoot(
      t,
      'card',
      Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [PageCard(entry: pages[0]), const SizedBox(height: 12), PageCard(entry: pages[2])],
          ),
        ),
      ),
    ),
  );
  testWidgets('shot practices', (t) => shoot(t, 'practices', PracticesPage(now: _now), height: 3000));
}
