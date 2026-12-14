// Temporary: renders the new dialogs at the Redmi's size for checking in CI.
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
import 'package:mindmate/features/auth/onboarding_page.dart';
import 'package:mindmate/features/auth/profile_actions.dart';
import 'package:mindmate/screens/main/account_actions.dart';
import 'package:mindmate/ui/notify.dart';
import 'package:mindmate/utils/indicator.dart';

class _Store implements ThemeModeStore {
  _Store(this.value);
  String? value;
  @override
  String? read() => value;
  @override
  void write(String v) => value = v;
}

class _Profile implements ProfileActions {
  @override
  Future<String?> suggestedName() async => null;
  @override
  Future<String?> saveName(String name) async => null;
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
    String theme,
    Widget home,
    Future<void> Function() before,
  ) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Store(theme)),
          profileActionsProvider.overrideWithValue(_Profile()),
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
    testWidgets('welcome $t', (tester) async {
      await shoot(tester, 'welcome_$t', t, const OnboardingPage(), () async {});
    });
    testWidgets('export $t', (tester) async {
      await shoot(tester, 'export_$t', t, bg, () async {
        showAppDialog<void>(exportChoiceDialog);
        await tester.pump(const Duration(milliseconds: 500));
      });
    });
    testWidgets('delete $t', (tester) async {
      await shoot(tester, 'delete_$t', t, bg, () async {
        showAppDialog<String>(
          (_) => const DeleteAccountDialog(needsPassword: true),
        );
        await tester.pump(const Duration(milliseconds: 500));
      });
    });
    testWidgets('loading $t', (tester) async {
      await shoot(tester, 'loading_$t', t, bg, () async {
        Indicator.showLoading();
        await tester.pump(const Duration(milliseconds: 300));
      });
    });
  }
}
