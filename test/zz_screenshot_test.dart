// Temporary: renders the main screens at phone and tablet sizes for checking.
import 'dart:async';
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
import 'package:mindmate/features/auth/welcome_page.dart';
import 'package:mindmate/features/checkin/checkin_page.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/me/account_settings.dart';
import 'package:mindmate/features/shell/dock.dart';
import 'package:mindmate/features/shell/main_shell.dart';
import 'package:mindmate/features/today/today_page.dart';
import 'package:mindmate/ui/adaptive.dart';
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

class _Store implements CheckinStore {
  _Store(this.items);
  final List<Checkin> items;
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value(items);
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

  final now = DateTime(2026, 12, 14, 17, 0);
  String ago(int d) => checkinDay(now.subtract(Duration(days: d)));
  final history = [
    Checkin(day: ago(5), mood: 3, sleepHours: 6.5),
    Checkin(day: ago(4), mood: 2, sleepHours: 5.5),
    Checkin(day: ago(3), mood: 3, sleepHours: 7),
    Checkin(day: ago(2), mood: 4, sleepHours: 7.5),
    Checkin(day: ago(1), mood: 4, sleepHours: 7),
    Checkin(day: ago(0), mood: 4, sleepHours: 7.5),
  ];

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    required Size size,
    required DockTab tab,
    required bool done,
    Widget? page,
    String theme = 'night',
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            themeModeStoreProvider.overrideWithValue(_Theme(theme)),
            accountSettingsProvider.overrideWithValue(_Acct()),
            checkinStoreProvider.overrideWithValue(
              _Store(done ? history : history.sublist(0, history.length - 1)),
            ),
            firstNameProvider.overrideWith((ref) => Stream.value('Siddhant')),
            ...dataOverrides(now: now),
            safetyRulesProvider.overrideWith(
              (ref) async => SafetyRules(
                crisis: const ['want to die'],
                elevated: const [],
                negated: const [],
                idioms: const [],
              ),
            ),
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
                builder: (context, child) =>
                    MmFrame(child: child ?? const SizedBox()),
                home: Consumer(
                  builder: (context, ref, _) {
                    Future.microtask(
                      () => ref.read(shellTabProvider.notifier).state = tab,
                    );
                    return page ??
                        const MainShell(
                          pages: {DockTab.me: SizedBox.shrink()},
                        );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: scale);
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
    } catch (e) {
      // ignore: avoid_print
      print('SHOT-FAIL $name $e');
    }
  }

  const sizes = {
    'small': Size(360, 800),
    'tall': Size(412, 915),
    'tabp': Size(800, 1280),
    'tabl': Size(1280, 800),
  };

  for (final e in sizes.entries) {
    final scale = e.value.width > 800 || e.value.height > 900 ? 0.75 : 1.0;
    testWidgets('today ask ${e.key}', (tester) async {
      await shoot(tester, 'today_ask_${e.key}',
          size: e.value, tab: DockTab.today, done: false, scale: scale);
    });
    testWidgets('today done ${e.key}', (tester) async {
      await shoot(tester, 'today_done_${e.key}',
          size: e.value, tab: DockTab.today, done: true, scale: scale);
    });
    testWidgets('pattern ${e.key}', (tester) async {
      await shoot(tester, 'pattern_${e.key}',
          size: e.value, tab: DockTab.pattern, done: true, scale: scale);
    });
    testWidgets('practices ${e.key}', (tester) async {
      await shoot(tester, 'practices_${e.key}',
          size: e.value, tab: DockTab.practices, done: true, scale: scale);
    });
    testWidgets('checkin ${e.key}', (tester) async {
      await shoot(tester, 'checkin_${e.key}',
          size: e.value,
          tab: DockTab.today,
          done: false,
          page: const CheckinPage(initialMood: 3),
          scale: scale);
    });
    testWidgets('welcome ${e.key}', (tester) async {
      await shoot(tester, 'welcome_${e.key}',
          size: e.value,
          tab: DockTab.today,
          done: false,
          page: const WelcomePage(),
          scale: scale);
    });
  }
  testWidgets('today day tall', (tester) async {
    await shoot(tester, 'today_day_tall',
        size: sizes['tall']!, tab: DockTab.today, done: false, theme: 'day');
  });
}
