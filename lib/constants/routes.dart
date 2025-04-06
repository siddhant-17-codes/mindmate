import 'package:mindmate/screens/onboarding/anonymous.dart';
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
import 'package:get/get.dart';

class AppRoutes {
  AppRoutes._(); // Prevent instantiation

  static final routes = [
    // GetPage(
    //   name: '/auth',
    //   page: () => AuthPage(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
    GetPage(
      name: '/',
      page: () => const WelcomePage(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    // GetPage(
    //   name: '/sign-up',
    //   page: () => const SignupPage(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
    // GetPage(
    //   name: '/log-in',
    //   page: () => const LoginPage(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
    // GetPage(
    //   name: '/forgot-password',
    //   page: () => const ForgotPassword(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
    // GetPage(
    //   name: '/email-verify',
    //   page: () => const EmailVerify(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
    // GetPage(
    //   name: '/reset-password',
    //   page: () => const ResetPassword(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
    // GetPage(
    //   name: '/onboarding',
    //   page: () => const OnBoarding(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
    // GetPage(
    //   name: '/personal-details',
    //   page: () => PersonalDetails(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
    // GetPage(
    //   name: '/anonymous',
    //   page: () => const Anonymous(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
    // GetPage(
    //   name: '/priority-task',
    //   page: () => const PriorityTaskPage(),
    //   transition: Transition.fadeIn,
    //   transitionDuration: const Duration(milliseconds: 500),
    // ),
  ];
}
