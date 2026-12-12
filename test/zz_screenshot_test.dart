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
import 'package:mindmate/features/practices/move_page.dart';
import 'package:mindmate/features/practices/plan_page.dart';
import 'package:mindmate/features/practices/poses_page.dart';
import 'package:mindmate/features/practices/practices_page.dart';
import 'package:mindmate/features/practices/quiet_page.dart';
import 'package:mindmate/features/practices/sound_page.dart';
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

  test('lock', () {
    // ignore: avoid_print
    for (final l in File('pubspec.lock').readAsLinesSync()) {
      // ignore: avoid_print
      print('LOCK $l');
    }
  });

  testWidgets(
    'screenshot: practices',
    (t) => shoot(t, 'practices', PracticesPage(now: _now), height: 4400),
  );
  testWidgets(
    'screenshot: practices day',
    (t) => shoot(
      t,
      'practices_day',
      PracticesPage(now: _now),
      theme: 'day',
      height: 2000,
    ),
  );
  testWidgets(
    'screenshot: today',
    (t) => shoot(t, 'today', TodayPage(now: _now)),
  );
  testWidgets(
    'screenshot: chooser',
    (t) => shoot(
      t,
      'chooser',
      TodayPage(now: _now),
      before: () async {
        await t.ensureVisible(find.text('Pick or write one'));
        await t.pumpAndSettle();
        await t.tap(find.text('Pick or write one'));
      },
    ),
  );
  testWidgets(
    'screenshot: plan',
    (t) => shoot(t, 'plan', PlanPage(plan: feelPlan(PracticeGoal.sleep))),
  );
  testWidgets(
    'screenshot: breathing',
    (t) => shoot(
      t,
      'breathing',
      BreathingPage(practice: practiceById('calm_sigh')!),
      height: 2400,
    ),
  );
  testWidgets(
    'screenshot: breathing running',
    (t) => shoot(
      t,
      'breathing_run',
      BreathingPage(practice: practiceById('slow_breathing')!),
      settle: false,
      before: () async {
        await t.ensureVisible(find.text('Start'));
        await t.pumpAndSettle();
        await t.tap(find.text('Start'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 3600));
      },
    ),
  );
  testWidgets(
    'screenshot: quiet',
    (t) => shoot(
      t,
      'quiet',
      QuietPage(practice: practiceById('quiet')!),
      settle: false,
      before: () async {
        await t.tap(find.text('Start'));
        await t.pump();
        await t.pump(const Duration(seconds: 3));
      },
    ),
  );
  testWidgets(
    'screenshot: sound',
    (t) => shoot(t, 'sound', SoundPage(practice: practiceById('sound_rain')!)),
  );
  testWidgets(
    'screenshot: pose',
    (t) => shoot(
      t,
      'pose',
      MovePage(practice: practiceById('warrior_pose')!),
      height: 2600,
    ),
  );
  testWidgets(
    'screenshot: flow running',
    (t) => shoot(
      t,
      'flow_run',
      MovePage(practice: practiceById('morning_flow')!),
      settle: false,
      before: () async {
        await t.tap(find.text('Start flow'));
        await t.pump();
        await t.pump(const Duration(seconds: 33));
      },
    ),
  );
  testWidgets(
    'screenshot: poses',
    (t) => shoot(t, 'poses', const PosesPage(), height: 2200),
  );
  testWidgets(
    'screenshot: after',
    (t) => shoot(
      t,
      'after',
      pushed(BreathingPage(practice: practiceById('calm_sigh')!)),
      before: () async {
        await t.tap(find.text('open'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Start'));
        await t.pumpAndSettle();
        await t.tap(find.text('Start'));
        await t.pump(const Duration(seconds: 2));
        await t.tap(find.text('Finish'));
      },
    ),
  );
}
