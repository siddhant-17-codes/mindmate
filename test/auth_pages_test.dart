import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/auth/auth_actions.dart';
import 'package:mindmate/features/auth/sign_in_page.dart';
import 'package:mindmate/features/auth/sign_up_page.dart';
import 'package:mindmate/features/auth/splash_page.dart';
import 'package:mindmate/features/auth/welcome_page.dart';

class _Store implements ThemeModeStore {
  String? value;
  @override
  String? read() => value;
  @override
  void write(String v) => value = v;
}

class _FakeAuth implements AuthActions {
  final calls = <String>[];
  String? reply;

  @override
  Future<String?> signIn(String email, String password) async {
    calls.add('signIn $email');
    return reply;
  }

  @override
  Future<String?> createAccount(String email, String password) async {
    calls.add('create $email');
    return reply;
  }

  @override
  Future<String?> signInWithGoogle() async {
    calls.add('google');
    return reply;
  }

  @override
  Future<String?> sendPasswordReset(String email) async {
    calls.add('reset $email');
    return reply;
  }
}

void main() {
  late _FakeAuth auth;
  late _Store store;

  setUp(() {
    auth = _FakeAuth();
    store = _Store();
  });

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authActionsProvider.overrideWithValue(auth),
          themeModeStoreProvider.overrideWithValue(store),
        ],
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
    matching: find.byType(TextField),
  );

  testWidgets('sign-in checks the form before calling the service', (
    tester,
  ) async {
    await show(tester, const SignInPage());

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(auth.calls, isEmpty);

    await tester.enterText(field('Email'), 'a@b.co');
    await tester.enterText(field('Password'), 'secret');
    auth.reply = 'Email or password is incorrect.';
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(auth.calls, ['signIn a@b.co']);
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
  });

  testWidgets('sign-up stops when the passwords differ', (tester) async {
    await show(tester, const SignUpPage());

    await tester.enterText(field('Email'), 'a@b.co');
    await tester.enterText(field('Password'), 'longenough');
    await tester.enterText(field('Confirm password'), 'different');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(find.text('The two passwords are different.'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('Google button calls Google sign-in', (tester) async {
    await show(tester, const SignInPage());
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(auth.calls, ['google']);
  });

  testWidgets('welcome shows both ways in and the AI note', (tester) async {
    await show(tester, const WelcomePage());
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);
    expect(find.textContaining('not a person'), findsOneWidget);
  });

  testWidgets('the theme switch flips Night to Day and is remembered', (
    tester,
  ) async {
    await show(tester, const WelcomePage());
    expect(Theme.of(tester.element(find.text('Get started'))).brightness,
        Brightness.dark);

    await tester.tap(find.byTooltip('Switch to Day'));
    await tester.pumpAndSettle();

    expect(Theme.of(tester.element(find.text('Get started'))).brightness,
        Brightness.light);
    expect(store.value, 'day');
  });

  testWidgets('splash plays the moonrise and shows the name', (tester) async {
    await show(tester, const SplashPage());
    expect(find.text('MindMate'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
