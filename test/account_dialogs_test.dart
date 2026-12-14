import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_colors.dart';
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

void main() {
  Future<void> app(WidgetTester tester, Widget home, {bool dark = true}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Store(dark ? 'night' : 'day')),
          profileActionsProvider.overrideWithValue(_Profile()),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            navigatorKey: rootNavigatorKey,
            themeMode: ref.watch(themeModeProvider),
            theme: MmTheme.day(),
            darkTheme: MmTheme.night(),
            home: home,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('deleting needs the word, and the password when there is one', (
    tester,
  ) async {
    String? answer = 'untouched';
    await app(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => answer = await showAppDialog<String>(
            (_) => const DeleteAccountDialog(needsPassword: true),
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    Finder del() => find.widgetWithText(OutlinedButton, 'Delete everything');
    expect(tester.widget<OutlinedButton>(del()).onPressed, isNull);

    await tester.enterText(find.byType(TextField).first, 'DELETE');
    await tester.pump();
    expect(tester.widget<OutlinedButton>(del()).onPressed, isNull);

    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.pump();
    expect(tester.widget<OutlinedButton>(del()).onPressed, isNotNull);

    await tester.tap(del());
    await tester.pumpAndSettle();
    expect(answer, 'secret');
  });

  testWidgets('keeping the account closes with nothing', (tester) async {
    String? answer = 'untouched';
    await app(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => answer = await showAppDialog<String>(
            (_) => const DeleteAccountDialog(needsPassword: false),
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.tap(find.text('Keep my account'));
    await tester.pumpAndSettle();
    expect(answer, isNull);
  });

  testWidgets('the export choice offers save, share and cancel', (tester) async {
    await app(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAppDialog<void>(exportChoiceDialog),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Save to my phone'), findsOneWidget);
    expect(find.text('Share…'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('the loading card opens and closes only itself', (tester) async {
    await app(tester, const Scaffold(body: Text('page')));
    Indicator.showLoading();
    await tester.pump();
    expect(find.byKey(const Key('loading')), findsOneWidget);
    Indicator.closeLoading();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('loading')), findsNothing);
    expect(find.text('page'), findsOneWidget);
  });

  for (final dark in [true, false]) {
    testWidgets('the 13+ line is readable in ${dark ? 'Night' : 'Day'}', (
      tester,
    ) async {
      await app(tester, const OnboardingPage(), dark: dark);
      final label = tester.widget<Text>(find.text('I am 13 or older'));
      final colors = dark ? MmTheme.night() : MmTheme.day();
      expect(label.style!.color, colors.extension<MmColors>()!.text);
    });
  }
}
