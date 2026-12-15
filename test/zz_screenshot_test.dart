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
import 'package:mindmate/features/irene/irene_history_store.dart';
import 'package:mindmate/features/irene/irene_page.dart';
import 'package:mindmate/features/irene/irene_settings.dart';
import 'package:mindmate/screens/screening/screening_choice_page.dart';
import 'package:mindmate/services/api/companion_api.dart';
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
import 'irene_test.dart' show FakeApi, loadBank, loadRules, fixedNow;

class _IreneSettings implements IreneSettingsStore {
  @override
  bool? readSeesPattern() => true;
  @override
  void writeSeesPattern(bool v) {}
}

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
  // Five weeks of check-ins; the last week drifts below the person's usual.
  List<Checkin> weeks({required bool todayDone}) {
    const base = [4, 3, 4, 3, 4, 4, 3];
    final out = <Checkin>[];
    for (var d = 34; d >= (todayDone ? 0 : 1); d--) {
      final recent = d < 7;
      final mood = recent ? (d.isEven ? 2 : 1) : base[d % 7];
      out.add(Checkin(
        day: ago(d),
        mood: mood,
        energy: recent ? 2 : 3 + d % 2,
        sleepHours: recent ? 5.0 + (d % 3) * 0.5 : 7.0 + (d % 3) * 0.5,
        tags: recent ? const ['exams'] : (d % 4 == 0 ? const ['friends'] : const []),
      ));
    }
    return out;
  }

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    DockTab tab = DockTab.today,
    bool done = true,
    Widget? page,
    String theme = 'night',
    Future<void> Function(WidgetTester)? act,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            themeModeStoreProvider.overrideWithValue(_Theme(theme)),
            accountSettingsProvider.overrideWithValue(_Acct()),
            checkinStoreProvider.overrideWithValue(_Store(weeks(todayDone: done))),
            firstNameProvider.overrideWith((ref) => Stream.value('Siddhant')),
            ...dataOverrides(now: now),
            safetyRulesProvider.overrideWith((ref) async => loadRules()),
            steadyBankProvider.overrideWith((ref) async => loadBank()),
            companionApiProvider.overrideWithValue(() => FakeApi([[], []])),
            ireneUidProvider.overrideWith((_) => Stream.value('shot')),
            ireneHistoryStoreProvider.overrideWithValue(
              (_) => MemoryIreneHistoryStore(),
            ),
            ireneClockProvider.overrideWithValue(() => fixedNow),
            ireneSettingsStoreProvider.overrideWithValue(_IreneSettings()),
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
                home: Consumer(
                  builder: (context, ref, _) {
                    Future.microtask(
                      () => ref.read(shellTabProvider.notifier).state = tab,
                    );
                    return page ??
                        const MainShell(pages: {DockTab.me: SizedBox.shrink()});
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (act != null) await act(tester);
      await tester.pump(const Duration(milliseconds: 400));
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.6);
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
    } catch (e) {
      // ignore: avoid_print
      print('SHOT-FAIL $name $e');
    }
  }

  Future<void> say(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('irene-input')), text);
    await tester.pump();
    await tester.tap(find.byKey(const Key('irene-send')));
    await tester.pumpAndSettle();
  }

  testWidgets('welcome', (t) => shoot(t, 'welcome', page: const WelcomePage()));
  testWidgets('today', (t) => shoot(t, 'today', done: false));
  testWidgets('today signal', (t) => shoot(t, 'today_signal'));
  testWidgets('today day', (t) => shoot(t, 'today_day', theme: 'day'));
  testWidgets('checkin', (t) => shoot(t, 'checkin', done: false, page: const CheckinPage(initialMood: 3)));
  testWidgets('pattern', (t) => shoot(t, 'pattern', tab: DockTab.pattern));
  testWidgets('practices', (t) => shoot(t, 'practices', tab: DockTab.practices));
  testWidgets('practices day', (t) => shoot(t, 'practices_day', tab: DockTab.practices, theme: 'day'));
  testWidgets('screening', (t) => shoot(t, 'screening', page: const ScreeningChoicePage()));
  testWidgets('irene start', (t) => shoot(t, 'irene_start', page: const IrenePage()));
  testWidgets('irene chat', (t) => shoot(t, 'irene_chat', page: const IrenePage(), act: (t) => say(t, 'I feel so lonely')));
  testWidgets('irene crisis', (t) => shoot(t, 'irene_crisis', page: const IrenePage(), act: (t) => say(t, 'I want to end my life')));
}
