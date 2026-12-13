import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../ui/notify.dart';
import '../features/auth/forgot_password_page.dart';
import '../features/auth/onboarding_page.dart';
import '../features/auth/sign_in_page.dart';
import '../features/auth/sign_up_page.dart';
import '../features/auth/splash_page.dart';
import '../features/auth/verify_email_page.dart';
import '../features/auth/welcome_page.dart';
import '../features/checkin/checkin_page.dart';
import '../features/irene/irene_chat.dart' show IreneTopic;
import '../features/irene/irene_page.dart';
import '../features/me/me_page.dart';
import '../features/practices/practices_page.dart';
import '../features/shell/main_shell.dart';
import '../screens/screening/screening_choice_page.dart';

/// Every screen of the app, by path.
final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/auth',
  routes: appRoutes,
);

GoRoute _page(String path, Widget Function(GoRouterState state) build) =>
    GoRoute(path: path, builder: (context, state) => build(state));

final List<GoRoute> appRoutes = [
  _page('/auth', (_) => const SplashPage()),
  _page('/', (_) => const WelcomePage()),
  _page('/sign-up', (_) => const SignUpPage()),
  _page('/log-in', (_) => const SignInPage()),
  _page('/forgot-password', (_) => const ForgotPasswordPage()),
  _page('/email-verify', (_) => const VerifyEmailPage()),
  _page('/reset-password', (_) => const ResetLinkSentPage()),
  _page('/onboarding', (_) => const OnboardingPage()),
  _page('/home-page', (_) => const MainShell()),
  _page(
    '/checkin',
    (s) => CheckinPage(
      initialMood: s.extra is int ? s.extra as int : null,
      editing: s.extra is Checkin ? s.extra as Checkin : null,
    ),
  ),
  _page('/profile', (_) => const MePage()),
  _page('/balance', (_) => const PracticesPage()),
  _page('/screening', (_) => const ScreeningChoicePage()),
  _page(
    '/chat',
    (s) => IrenePage(topic: s.extra is IreneTopic ? s.extra as IreneTopic : null),
  ),
];
