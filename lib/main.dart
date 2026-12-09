import 'package:mindmate/bindings/auth_binding.dart';
import 'package:mindmate/bindings/home_binding.dart';
import 'package:mindmate/bindings/login_binding.dart';
import 'package:mindmate/bindings/main_screen_binding.dart';
import 'package:mindmate/bindings/onboarding_binding.dart';
import 'package:mindmate/bindings/profile_binding.dart';
import 'package:mindmate/bindings/sign_up_binding.dart';
//import 'package:mindmate/bindings/specialist_binding.dart';
import 'package:mindmate/bindings/survey_binding.dart';

import 'package:mindmate/bindings/task_binding.dart';
import 'package:mindmate/constants/routes.dart';
import 'package:mindmate/constants/themes.dart';
import 'package:mindmate/services/local_data.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
//import 'package:mindmate/screens/welcome/welcome_page.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Phone storage must be ready before anything reads it. Controllers start
  // reading as soon as they are created, and a read before this finishes
  // sees an empty box (that lost the task list on every cold start).
  await GetStorage.init();
  await removeLegacyLocalKeys(DeviceValues());
  await Firebase.initializeApp();
  await loadServices();
  loadDependencies();
  runApp(const MyApp());
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
}

Future<void> loadServices() async {}

void loadDependencies() {
  AuthBinding().dependencies();
  OnboardingBinding().dependencies();
  SurveyBinding().dependencies();
  MainScreenBinding().dependencies();
  SignUpBinding().dependencies();
  LoginBinding().dependencies();
  HomeBinding().dependencies();
  TaskListBinding().dependencies();
  //SpecialistBinding().dependencies();
  ProfileBinding().dependencies();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Mindmate - Mental Health Companion',
      initialRoute: "/auth",
      getPages: AppRoutes.routes,
      debugShowCheckedModeBanner: false,
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 500),
      themeMode: ThemeMode.light,
      theme: AppThemes.lightTheme,
      // Fill SizeConfig for every screen before it builds. Screens used to
      // rely on welcome/login having done it, so opening straight on home
      // after a restored session crashed with a null check.
      builder: (context, child) {
        SizeConfig().init(context);
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
