// Temporary: renders the new screens at the Redmi's size for checking in CI.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/me/account_settings.dart';
import 'package:mindmate/features/me/licences_page.dart';
import 'package:mindmate/features/shell/dock.dart';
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

class _Acct implements AccountSettings {
  @override
  bool get usesPassword => true;
  @override
  String? get email => 'siddhant@example.com';
  @override
  Future<String?> changeEmail(String password, String newEmail) async => null;
  @override
  Future<String?> changePassword(String current, String next) async => null;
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
          accountSettingsProvider.overrideWithValue(_Acct()),
          licenceSourceProvider.overrideWithValue(
            Stream.fromIterable([
              const LicenseEntryWithLineBreaks(['flutter'], 'Redistribution and use in source and binary forms'),
              const LicenseEntryWithLineBreaks(['riverpod'], 'Permission is hereby granted, free of charge'),
              const LicenseEntryWithLineBreaks(['firebase_core'], 'Apache License Version 2.0'),
              const LicenseEntryWithLineBreaks(['go_router'], 'Redistribution and use in source and binary forms'),
            ]),
          ),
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
    for (final tab in [DockTab.today, DockTab.me]) {
      testWidgets('dock $t ${tab.name}', (tester) async {
        await shoot(
          tester,
          'dock_${t}_${tab.name}',
          t,
          Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: Dock(
              current: tab,
              onTab: (_) {},
              onIrene: () {},
              badges: const {DockTab.today},
            ),
          ),
          () async {},
        );
      });
    }
  }
  for (final t in ['night', 'day']) {
    testWidgets('licences $t', (tester) async {
      await shoot(tester, 'licences_$t', t, const LicencesPage(), () async {});
    });
  }
  testWidgets('email', (tester) async {
    await shoot(tester, 'email_night', 'night', bg, () async {
      showChangeEmail(rootNavigatorKey.currentContext!);
      await tester.pump(const Duration(milliseconds: 600));
    });
  });
}
