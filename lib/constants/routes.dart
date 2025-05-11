import 'package:mindmate/bindings/chat_binding.dart';
import 'package:mindmate/screens/onboarding/anonymous.dart';
import 'package:mindmate/screens/main/home_page.dart';
//import 'package:mindmate/screens/main/main_screen.dart';
import 'package:mindmate/screens/onboarding/onboarding.dart';
import 'package:mindmate/screens/onboarding/personal_details.dart';
import 'package:mindmate/screens/onboarding/priority_task.dart';
import 'package:mindmate/screens/welcome/auth_page.dart';
import 'package:mindmate/screens/welcome/verify_email.dart';
import 'package:mindmate/screens/welcome/forgot_password.dart';
import 'package:mindmate/screens/welcome/login.dart';
import 'package:mindmate/screens/welcome/reset_password.dart';
import 'package:mindmate/screens/welcome/signup.dart';
import 'package:mindmate/screens/welcome/welcome_page.dart';

// Add these imports at the top
import 'package:mindmate/screens/main/profile_page.dart';
import 'package:mindmate/screens/main/balance_page.dart';
import 'package:mindmate/screens/productivity/task_list.dart';
import 'package:mindmate/screens/survey/survey_screen.dart';
import 'package:mindmate/screens/survey/night_checkin_screen.dart';
import 'package:mindmate/screens/survey/night_checkin_intro_screen.dart';
import 'package:mindmate/screens/survey/survey_intro_screen.dart';
import 'package:mindmate/screens/survey/survey_options_screen.dart';

import 'package:mindmate/screens/survey/mood_assessment_options_page.dart';
import 'package:mindmate/screens/survey/mood_assessment_screen.dart';
import 'package:mindmate/screens/survey/mood_assessment_result_screen.dart';
import 'package:mindmate/screens/survey/mood_suggestion_screen.dart';
import 'package:mindmate/screens/chat/chat_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:get/get.dart';

class AppRoutes {
  AppRoutes._(); // Prevent instantiation

  static final routes = [
    GetPage(
      name: '/auth',
      page: () => AuthPage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: '/',
      page: () => const WelcomePage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: '/sign-up',
      page: () => const SignupPage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: '/log-in',
      page: () => const LoginPage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: '/home-page',
      page: () => const HomePage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: '/profile',
      page: () {
        final user = Get.arguments as User?;
        return ProfilePage(user: user);
      },
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: '/balance',
      page: () => const BalancePage(),
      transition: Transition.fadeIn,
      transitionDuration: Duration(milliseconds: 500),
    ),
    GetPage(
      name: '/tasks',
      page: () => const TaskList(),
      transition: Transition.fadeIn,
      transitionDuration: Duration(milliseconds: 500),
    ),
    GetPage(
      name: '/survey',
      page: () => const SurveyOptionsScreen(),
      transition: Transition.fadeIn,
      transitionDuration: Duration(milliseconds: 500),
    ),
    GetPage(
      name: '/survey-intro',
      page: () => const SurveyIntroScreen(),
      transition: Transition.fadeIn,
      transitionDuration: Duration(milliseconds: 500),
    ),
    GetPage(
      name: '/survey-screen',
      page: () => const SurveyScreen(), // already implemented
      transition: Transition.rightToLeft,
    ),

    GetPage(
      name: '/night-checkin-intro',
      page: () => const NightCheckinIntroScreen(),
      transition: Transition.fadeIn,
      transitionDuration: Duration(milliseconds: 500),
    ),
    GetPage(
      name: '/night-checkin',
      page: () => const NightCheckInScreen(),
      transition: Transition.rightToLeft,
    ),

    GetPage(
      name: '/mood-assessment-options',
      page: () => const MoodAssessmentOptionsPage(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    // Mood Assessment Screen Route
    /* GetPage(
      name: '/mood-assessment',
      page: () => const MoodAssessmentScreen(),
      transition: Transition.rightToLeftWithFade,
      transitionDuration: const Duration(milliseconds: 400),
    ), */
    GetPage(
      name: '/mood-assessment',
      page: () {
        final moodType = Get.arguments as String;
        return MoodAssessmentScreen(moodType: moodType);
      },
      transition: Transition.rightToLeftWithFade,
      transitionDuration: const Duration(milliseconds: 400),
    ),

    // Mood Assessment Result Screen Route
    GetPage(
      name: '/mood-assessment-result',
      page:
          () => MoodAssessmentResultScreen(
            moodType: Get.arguments['moodType'],
            score: Get.arguments['score'],
          ),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 400),
    ),

    // Mood Suggestion Screen Route
    GetPage(
      name: '/mood-suggestion',
      page:
          () => MoodSuggestionScreen(
            moodType: Get.arguments['moodType'],
            score: Get.arguments['score'],
          ),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),

    GetPage(
      name: '/forgot-password',
      page: () => const ForgotPassword(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: '/email-verify',
      page: () => const EmailVerify(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: '/reset-password',
      page: () => const ResetPassword(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: '/onboarding',
      page: () => const OnBoarding(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: '/personal-details',
      page: () => PersonalDetails(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: '/anonymous',
      page: () => const Anonymous(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: '/priority-task',
      page: () => const PriorityTaskPage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: '/chat',
      page: () => ChatScreen(),
      binding: ChatBinding(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),
  ];
}
