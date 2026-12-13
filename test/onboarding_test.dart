import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/auth/onboarding_page.dart';
import 'package:mindmate/features/auth/profile_actions.dart';

class _Store implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

class _Profile implements ProfileActions {
  final saved = <String>[];

  @override
  Future<String?> suggestedName() async => 'Sid';

  @override
  Future<String?> saveName(String name) async {
    saved.add(name);
    return null;
  }
}

void main() {
  late _Profile profile;

  setUp(() => profile = _Profile());

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileActionsProvider.overrideWithValue(profile),
          themeModeStoreProvider.overrideWithValue(_Store()),
        ],
        child: const MaterialApp(home: OnboardingPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts with the name the sign-in gave', (tester) async {
    await show(tester);
    expect(find.text('Welcome to MindMate'), findsOneWidget);
    expect(find.text('Sid'), findsOneWidget);
  });

  testWidgets('needs a name and the age check before saving', (tester) async {
    await show(tester);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.ensureVisible(find.byKey(const Key('onboarding-continue')));
    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pump();
    expect(find.textContaining('nickname'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'Sid');
    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pump();
    expect(find.text('MindMate is for people aged 13 and over.'), findsOneWidget);
    expect(profile.saved, isEmpty);
  });
}
