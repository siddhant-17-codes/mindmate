import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../features/auth/forgot_password_page.dart';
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
import '../screens/onboarding/anonymous.dart';
import '../screens/onboarding/onboarding.dart';
import '../screens/onboarding/personal_details.dart';
import '../screens/onboarding/priority_task.dart';
import '../screens/productivity/task_list.dart';
import '../screens/screening/screening_choice_page.dart';
import '../screens/survey/night_checkin_intro_screen.dart';
import '../screens/survey/night_checkin_screen.dart';
import '../screens/survey/survey_intro_screen.dart';
import '../screens/survey/survey_options_screen.dart';
import '../screens/survey/survey_screen.dart';

/// Every screen of the app, by path.
///
/// The router uses GetX's navigator key, so GetX snackbars and dialogs keep
/// working while screens move off GetX one by one.
final GoRouter appRouter = GoRouter(
  navigatorKey: Get.key,
  initialLocation: '/auth',
  observers: [GetObserver(null, Get.routing)],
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
  _page('/onboarding', (_) => const OnBoarding()),
  _page('/personal-details', (_) => const PersonalDetails()),
  _page('/anonymous', (_) => const Anonymous()),
  _page('/priority-task', (_) => const PriorityTaskPage()),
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
  _page('/tasks', (_) => const TaskList()),
  _page(
    '/survey',
    (s) => SurveyOptionsScreen(
      showThankYou: s.extra is Map && (s.extra as Map)['showThankYou'] == true,
    ),
  ),
  _page('/survey-intro', (_) => const SurveyIntroScreen()),
  _page('/survey-screen', (_) => const SurveyScreen()),
  _page('/night-checkin-intro', (_) => const NightCheckinIntroScreen()),
  _page('/night-checkin', (_) => const NightCheckInScreen()),
  _page('/screening', (_) => const ScreeningChoicePage()),
  _page(
    '/chat',
    (s) => IrenePage(topic: s.extra is IreneTopic ? s.extra as IreneTopic : null),
  ),
];
