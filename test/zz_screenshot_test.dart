// Temporary: renders screens at the Redmi 10A's size with the real fonts and
// prints them as base64 PNG so they can be checked from the CI log.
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
import 'package:mindmate/features/me/me_page.dart';
import 'package:mindmate/features/pattern/pattern_data.dart';
import 'package:mindmate/features/practices/breathing_page.dart';
import 'package:mindmate/features/practices/audio.dart';
import 'package:mindmate/features/practices/moment_page.dart';
import 'package:mindmate/features/practices/move_page.dart';
import 'package:mindmate/features/practices/music_widgets.dart';
import 'package:mindmate/features/practices/poses_page.dart';
import 'package:mindmate/features/practices/practices_page.dart';
import 'package:mindmate/features/today/today_page.dart';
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

final _now = DateTime(2026, 12, 12, 15, 40);
String _ago(int d) => checkinDay(_now.subtract(Duration(days: d)));

class _Store implements CheckinStore {
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value([
    for (var d = 34; d >= 7; d--)
      Checkin(day: _ago(d), mood: d.isEven ? 4 : 3, sleepHours: d % 3 == 0 ? 5.5 : 7.5),
    for (var d = 6; d >= 0; d--) Checkin(day: _ago(d), mood: 1, sleepHours: 5.5),
  ]);
  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {}
}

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
    final pub = Platform.environment['PUB_CACHE'] ??
        '${Platform.environment['HOME']}/.pub-cache';
    final fa = Directory('$pub/hosted/pub.dev')
        .listSync()
        .whereType<Directory>()
        .where((d) => d.path.contains('font_awesome_flutter-'))
        .toList();
    if (fa.isNotEmpty) {
      await _font('packages/font_awesome_flutter/FontAwesomeBrands', [
        '${fa.first.path}/lib/fonts/fa-brands-400.ttf',
      ]);
      await _font('packages/font_awesome_flutter/FontAwesomeSolid', [
        '${fa.first.path}/lib/fonts/fa-solid-900.ttf',
      ]);
    }
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      await _font('MaterialIcons', [
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
    }
  });

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget page, {
    String theme = 'night',
    Future<void> Function()? before,
    double height = 1600,
    bool settle = true,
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
          firstNameProvider.overrideWith((ref) => Stream.value('Siddhant')),
          emailProvider.overrideWithValue('siddhantt649@gmail.com'),
          ...dataOverrides(
            now: _now,
            screenings: FakeScreenings()
              ..items.addAll([
                ScreeningRecord(Instrument.phq9, 4, DateTime(2026, 11, 1)),
                ScreeningRecord(Instrument.phq9, 9, DateTime(2026, 12, 1)),
              ]),
            circle: FakeCircle()
              ..people.addAll(const [
                CirclePerson(id: 'a', name: 'Rakesh', phone: '919876543210'),
                CirclePerson(id: 'b', name: 'Didi', phone: '919876543211'),
              ]),
          ),
          meActionsProvider.overrideWithValue(
            MeActions(
              exportData: () async {},
              deleteAccount: () async {},
              signOut: () async {},
            ),
          ),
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
      if (settle) await tester.pumpAndSettle();
    }
    // Images load for real, outside the fake clock.
    for (var round = 0; round < 2; round++) {
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e);
        }
      });
      await tester.pump(const Duration(milliseconds: 16));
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

  Widget pushed(Widget page) => Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => page)),
          child: const Text('open'),
        ),
      ),
    ),
  );

  Future<void> open(WidgetTester t) async {
    await t.tap(find.text('open'));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'screenshot: practices',
    (t) => shoot(t, 'practices', PracticesPage(now: _now), height: 4600),
  );
  testWidgets(
    'screenshot: practices day',
    (t) => shoot(t, 'practices_day', PracticesPage(now: _now), theme: 'day', height: 2400),
  );
  testWidgets(
    'screenshot: moment intro',
    (t) => shoot(t, 'm_intro', pushed(MomentPage(moment: momentById('cant_sleep')!)),
        before: () => open(t)),
  );
  testWidgets(
    'screenshot: moment breathe',
    (t) => shoot(t, 'm_breathe', pushed(MomentPage(moment: momentById('pressure')!)),
        settle: false,
        before: () async {
          await open(t);
          await t.tap(find.textContaining('Begin'));
          await t.pump(const Duration(milliseconds: 2500));
        }),
  );
  testWidgets(
    'screenshot: moment move',
    (t) => shoot(t, 'm_move', pushed(MomentPage(moment: momentById('body_tense')!)),
        settle: false,
        before: () async {
          await open(t);
          await t.tap(find.textContaining('Begin'));
          await t.pump(const Duration(seconds: 2));
        }),
  );
  testWidgets(
    'screenshot: moment ground',
    (t) => shoot(t, 'm_ground', pushed(MomentPage(moment: momentById('panic')!)),
        settle: false,
        before: () async {
          await open(t);
          await t.pump(const Duration(seconds: 62));
        }),
  );
  testWidgets(
    'screenshot: moment write',
    (t) => shoot(t, 'm_write', pushed(MomentPage(moment: momentById('mind_racing')!)),
        settle: false,
        before: () async {
          await open(t);
          await t.tap(find.textContaining('Begin'));
          await t.pump(const Duration(seconds: 1));
        }),
  );
  testWidgets(
    'screenshot: moment rest',
    (t) => shoot(t, 'm_rest', pushed(MomentPage(moment: momentById('cant_sleep')!)),
        settle: false,
        before: () async {
          await open(t);
          await t.tap(find.textContaining('Begin'));
          await t.pump();
          for (var i = 0; i < 13; i++) {
            await t.pump(const Duration(seconds: 10));
          }
        }),
  );
  testWidgets(
    'screenshot: breathing in',
    (t) => shoot(t, 'breath_in', pushed(BreathingPage(practice: practiceById('slow_breathing')!)),
        settle: false,
        before: () async {
          await open(t);
          await t.pump(const Duration(milliseconds: 6800));
        }),
  );
  testWidgets(
    'screenshot: breathing ready',
    (t) => shoot(t, 'breath_ready', pushed(BreathingPage(practice: practiceById('calm_sigh')!)),
        settle: false,
        before: () async {
          await open(t);
          await t.pump(const Duration(milliseconds: 500));
        }),
  );
  testWidgets(
    'screenshot: now playing',
    (t) => shoot(t, 'now_playing', pushed(const NowPlayingPage()), height: 2200,
        before: () async {
          final c = ProviderScope.containerOf(t.element(find.text('open')));
          await c.read(musicProvider).play(tracks.first);
          await c.read(musicProvider).setLayer('rain');
          await open(t);
        }),
  );
  testWidgets(
    'screenshot: mini player',
    (t) => shoot(t, 'mini', Scaffold(
          body: PracticesPage(now: _now),
          bottomNavigationBar: const MiniPlayer(),
        ),
        before: () async {
          final c = ProviderScope.containerOf(t.element(find.byType(PracticesPage)));
          await c.read(musicProvider).play(tracks[6]);
        }),
  );
  testWidgets(
    'screenshot: move setup',
    (t) => shoot(t, 'move_setup', pushed(MovePage(practice: practiceById('cat_cow')!)), height: 2000,
        settle: false, before: () => open(t)),
  );
  testWidgets(
    'screenshot: move session',
    (t) => shoot(t, 'move_session', pushed(MovePage(practice: practiceById('wind_down')!)),
        settle: false,
        before: () async {
          await open(t);
          await t.tap(find.text('Start flow'));
          await t.pump(const Duration(seconds: 62));
        }),
  );
  testWidgets(
    'screenshot: poses',
    (t) => shoot(t, 'poses', pushed(const PosesPage()), height: 3400, before: () => open(t)),
  );
  testWidgets(
    'screenshot: why sheet night',
    (t) => shoot(t, 'why_night', pushed(MomentPage(moment: momentById('mind_racing')!)),
        before: () async {
          await open(t);
          await t.tap(find.text('Why?'));
          await t.pumpAndSettle();
        }),
  );
  testWidgets(
    'screenshot: why sheet day',
    (t) => shoot(t, 'why_day', pushed(MomentPage(moment: momentById('mind_racing')!)),
        theme: 'day',
        before: () async {
          await open(t);
          await t.tap(find.text('Why?'));
          await t.pumpAndSettle();
        }),
  );
  testWidgets(
    'screenshot: after sheet',
    (t) => shoot(t, 'after_sheet', pushed(MovePage(practice: practiceById('cobra')!)),
        settle: false,
        before: () async {
          await open(t);
          await t.tap(find.textContaining('Start'));
          await t.pump(const Duration(seconds: 2));
          await t.tap(find.text('Finish'));
          for (var i = 0; i < 10; i++) {
            await t.pump(const Duration(milliseconds: 100));
          }
        }),
  );
}
