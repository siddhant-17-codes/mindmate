import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import '../screens/chat/chat_screen.dart';
import '../screens/main/balance_page.dart';
import '../screens/main/home_page.dart';
import '../screens/main/profile_page.dart';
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
import '../screens/welcome/forgot_password.dart';
import '../screens/welcome/login.dart';
import '../screens/welcome/reset_password.dart';
import '../screens/welcome/signup.dart';
import '../screens/welcome/splash_page.dart';
import '../screens/welcome/verify_email.dart';
import '../screens/welcome/welcome_page.dart';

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
  _page('/sign-up', (_) => const SignupPage()),
  _page('/log-in', (_) => const LoginPage()),
  _page('/forgot-password', (_) => const ForgotPassword()),
  _page('/email-verify', (_) => const EmailVerify()),
  _page('/reset-password', (_) => const ResetPassword()),
  _page('/onboarding', (_) => const OnBoarding()),
  _page('/personal-details', (_) => const PersonalDetails()),
  _page('/anonymous', (_) => const Anonymous()),
  _page('/priority-task', (_) => const PriorityTaskPage()),
  _page('/home-page', (_) => const HomePage()),
  _page('/profile', (s) => ProfilePage(user: s.extra is User ? s.extra as User : null)),
  _page('/balance', (_) => const BalancePage()),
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
  _page('/chat', (_) => const ChatScreen()),
];
