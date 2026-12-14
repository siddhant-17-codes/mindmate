import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/auth/profile_actions.dart';
import 'package:mindmate/features/me/account_settings.dart';

class _Store implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

class _Profile implements ProfileActions {
  final saved = <String>[];
  String? fail;

  @override
  Future<String?> suggestedName() async => null;

  @override
  Future<String?> saveName(String name) async {
    if (fail != null) return fail;
    saved.add(name);
    return null;
  }
}

class _Settings implements AccountSettings {
  final calls = <(String, String)>[];
  String? fail;

  @override
  bool get usesPassword => true;

  @override
  Future<String?> changePassword(String current, String next) async {
    calls.add((current, next));
    return fail;
  }
}

void main() {
  group('checkNewPassword', () {
    test('asks for each part in turn', () {
      expect(checkNewPassword('', 'abcdefgh', 'abcdefgh'), isNotNull);
      expect(checkNewPassword('old-pass', 'short', 'short'), contains('8'));
      expect(
        checkNewPassword('old-pass1', 'old-pass1', 'old-pass1'),
        contains('not using'),
      );
      expect(
        checkNewPassword('old-pass1', 'new-pass12', 'new-pass13'),
        contains('different'),
      );
      expect(checkNewPassword('old-pass1', 'new-pass12', 'new-pass12'), isNull);
    });
  });

  group('dialogs', () {
    late _Profile profile;
    late _Settings settings;

    Future<void> open(WidgetTester tester, Widget dialog) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileActionsProvider.overrideWithValue(profile),
            accountSettingsProvider.overrideWithValue(settings),
            themeModeStoreProvider.overrideWithValue(_Store()),
          ],
          child: MaterialApp(
            theme: MmTheme.day(),
            home: Builder(
              builder:
                  (context) => Scaffold(
                    body: TextButton(
                      onPressed:
                          () => showDialog<void>(
                            context: context,
                            builder: (_) => dialog,
                          ),
                      child: const Text('open'),
                    ),
                  ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    setUp(() {
      profile = _Profile();
      settings = _Settings();
    });

    testWidgets('edit name starts with the current name and saves', (
      tester,
    ) async {
      await open(tester, const EditNameDialog(current: 'Sid'));
      expect(find.text('Sid'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '  Sidd ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(profile.saved, ['Sidd']);
      expect(find.text('What should we call you?'), findsNothing);
    });

    testWidgets('edit name will not save an empty name', (tester) async {
      await open(tester, const EditNameDialog(current: 'Sid'));
      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(profile.saved, isEmpty);
      expect(find.textContaining('Tell us what to call you'), findsOneWidget);
    });

    testWidgets('edit name shows a failure and stays open', (tester) async {
      profile.fail = 'No connection.';
      await open(tester, const EditNameDialog());
      await tester.enterText(find.byType(TextField), 'Sid');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('No connection.'), findsOneWidget);
      expect(find.text('What should we call you?'), findsOneWidget);
    });

    testWidgets('change password checks the form before asking Firebase', (
      tester,
    ) async {
      await open(tester, const ChangePasswordDialog());
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'old-pass1');
      await tester.enterText(fields.at(1), 'new-pass12');
      await tester.enterText(fields.at(2), 'new-pass99');
      await tester.tap(find.text('Change password').last);
      await tester.pump();
      expect(settings.calls, isEmpty);
      expect(find.textContaining('different'), findsOneWidget);
    });

    testWidgets('change password sends both passwords and closes', (
      tester,
    ) async {
      await open(tester, const ChangePasswordDialog());
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'old-pass1');
      await tester.enterText(fields.at(1), 'new-pass12');
      await tester.enterText(fields.at(2), 'new-pass12');
      await tester.tap(find.text('Change password').last);
      await tester.pumpAndSettle();
      expect(settings.calls, [('old-pass1', 'new-pass12')]);
      expect(find.text('Change your password'), findsNothing);
    });

    testWidgets('a wrong current password keeps the dialog open', (
      tester,
    ) async {
      settings.fail = 'Your current password did not match.';
      await open(tester, const ChangePasswordDialog());
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'nope-nope');
      await tester.enterText(fields.at(1), 'new-pass12');
      await tester.enterText(fields.at(2), 'new-pass12');
      await tester.tap(find.text('Change password').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Your current password did not match.'),
        findsOneWidget,
      );
      expect(find.text('Change your password'), findsOneWidget);
    });
  });
}
