// Temporary: renders the new screens at the Redmi's size for checking in CI.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/me/about_mindmate_sheet.dart';
import 'package:mindmate/features/me/account_settings.dart';
import 'package:mindmate/features/pattern/pattern_data.dart';
import 'package:mindmate/features/pattern/pattern_page.dart';
import 'package:mindmate/features/reminders/reminder_sheet.dart';
import 'package:mindmate/features/reminders/reminders.dart';
import 'package:mindmate/features/shell/dock.dart';
import 'package:mindmate/features/today/today_page.dart';
import 'package:mindmate/ui/notify.dart';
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

class _Checkins implements CheckinStore {
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value(const []);
  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {}
}

class _Reminders implements ReminderStore {
  @override
  ReminderSettings read() => const ReminderSettings(enabled: true);
  @override
  void write(ReminderSettings s) {}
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

  final now = DateTime(2026, 12, 14, 17, 0);

  Future<void> shoot(
    WidgetTester tester,
    String name,
    String theme,
    Widget home,
    Future<void> Function() before,
  ) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    final screenings = FakeScreenings()
      ..items.addAll([
        ScreeningRecord(Instrument.phq9, 4, DateTime(2026, 10, 20)),
        ScreeningRecord(Instrument.phq9, 9, DateTime(2026, 11, 8)),
        ScreeningRecord(Instrument.phq9, 7, DateTime(2026, 12, 6)),
      ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme(theme)),
          checkinStoreProvider.overrideWithValue(_Checkins()),
          reminderStoreProvider.overrideWithValue(_Reminders()),
          firstNameProvider.overrideWith((ref) => Stream.value('Sid')),
          ...dataOverrides(now: now, screenings: screenings),
        ],
        child: RepaintBoundary(
          key: key,
          child: Consumer(
            builder: (context, ref, _) => MaterialApp(
              navigatorKey: rootNavigatorKey,
              debugShowCheckedModeBanner: false,
              themeMode: ref.watch(themeModeProvider),
              theme: MmTheme.day(),
              darkTheme: MmTheme.night(),
              home: home,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await before();
    await tester.pump(const Duration(milliseconds: 400));
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    final b64 = base64Encode(bytes!);
    // ignore: avoid_print
    print('SHOT-BEGIN $name');
    for (var i = 0; i < b64.length; i += 900) {
      final end = i + 900 > b64.length ? b64.length : i + 900;
      // ignore: avoid_print
      print('SHOT $name ${b64.substring(i, end)}');
    }
    // ignore: avoid_print
    print('SHOT-END $name');
  }

  const bg = Scaffold(body: SizedBox.expand());

  for (final t in ['night', 'day']) {
    testWidgets('pattern $t', (tester) async {
      await shoot(tester, 'pattern_$t', t, PatternPage(now: now), () async {
        await tester.scrollUntilVisible(
          find.text('Mood and worry checks'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
        await tester.pumpAndSettle();
      });
    });
    testWidgets('dock $t', (tester) async {
      await shoot(
        tester,
        'dock_$t',
        t,
        Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: Dock(
            current: DockTab.pattern,
            onTab: (_) {},
            onIrene: () {},
            badges: const {DockTab.today},
          ),
        ),
        () async {},
      );
    });
  }
  testWidgets('reminder', (tester) async {
    await shoot(tester, 'reminder_night', 'night', bg, () async {
      showReminderSheet(rootNavigatorKey.currentContext!);
      await tester.pump(const Duration(milliseconds: 600));
    });
  });
  testWidgets('password', (tester) async {
    await shoot(tester, 'password_night', 'night', bg, () async {
      showChangePassword(rootNavigatorKey.currentContext!);
      await tester.pump(const Duration(milliseconds: 600));
    });
  });
  testWidgets('about', (tester) async {
    await shoot(tester, 'about_night', 'night', bg, () async {
      showAboutMindMate(rootNavigatorKey.currentContext!);
      await tester.pump(const Duration(milliseconds: 600));
    });
  });
}
