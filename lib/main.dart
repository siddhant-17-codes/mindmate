import 'dart:ui' show PlatformDispatcher;

import 'package:mindmate/app/router.dart';
import 'package:mindmate/controllers/auth_controller.dart';
import 'package:mindmate/ui/adaptive.dart';
import 'package:mindmate/ui/notify.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/services/crash_reporting.dart';
import 'package:mindmate/services/local_data.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_storage/get_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Phone storage must be ready before anything reads it. Controllers start
  // reading as soon as they are created, and a read before this finishes
  // sees an empty box (that lost the task list on every cold start).
  await GetStorage.init();
  await removeLegacyLocalKeys(DeviceValues());
  await Firebase.initializeApp();
  // Crash reports: anything that escapes the app is recorded (if the person
  // has not turned them off), then shown as usual.
  final crash = CrashReporting(
    store: DeviceCrashStore(),
    backend: FirebaseCrashBackend(),
  );
  await crash.start();
  FlutterError.onError = crash.onFlutterError;
  PlatformDispatcher.instance.onError = crash.onPlatformError;
  await loadServices();
  AuthController.to.start();
  runApp(
    ProviderScope(
      overrides: [crashReportingProvider.overrideWithValue(crash)],
      child: const MyApp(),
    ),
  );
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
}

Future<void> loadServices() async {}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // One theme for the whole app, so dialogs, messages and spinners match
    // the screens: Night or Day, as the person chose.
    return MaterialApp.router(
      title: 'MindMate',
      routerConfig: appRouter,
      scaffoldMessengerKey: rootMessengerKey,
      debugShowCheckedModeBanner: false,
      // Tablets and wide windows get a centred column; phones are unchanged.
      builder: (context, child) => MmFrame(child: child ?? const SizedBox()),
      themeMode: ref.watch(darkNowProvider) ? ThemeMode.dark : ThemeMode.light,
      theme: MmTheme.day(),
      darkTheme: MmTheme.night(),
    );
  }
}
