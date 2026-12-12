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
import 'package:mindmate/features/today/today_page.dart';
import 'package:mindmate/screens/screening/screening_choice_page.dart';
import 'package:mindmate_core/mindmate_core.dart';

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
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value([
    const Checkin(day: '2026-12-11', mood: 4),
    const Checkin(day: '2026-12-12', mood: 3),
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
  }) async {
    tester.view.physicalSize = const Size(720, 1600);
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

  testWidgets(
    'screenshot: screening choice',
    (t) => shoot(t, 'choice_night', const ScreeningChoicePage()),
  );
  testWidgets(
    'screenshot: screening info',
    (t) => shoot(
      t,
      'info_night',
      const ScreeningChoicePage(),
      before: () => t.tap(find.byTooltip('What is PHQ-9?')),
    ),
  );
  testWidgets(
    'screenshot: help sheet, Day',
    (t) => shoot(
      t,
      'help_day',
      TodayPage(now: DateTime(2026, 12, 12, 11, 30)),
      theme: 'day',
      before: () => t.tap(find.text('Help')),
    ),
  );
}
