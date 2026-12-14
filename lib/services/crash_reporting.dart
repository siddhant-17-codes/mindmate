import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_storage/get_storage.dart';
import 'package:logger/logger.dart';

final Logger _logger = Logger();

/// Where crash reports go. A seam, so the rules below can be tested without
/// Firebase.
abstract interface class CrashBackend {
  Future<void> setCollection(bool on);
  void fatalFlutter(FlutterErrorDetails details);
  void fatal(Object error, StackTrace stack);
}

class FirebaseCrashBackend implements CrashBackend {
  FirebaseCrashlytics get _crash => FirebaseCrashlytics.instance;

  @override
  Future<void> setCollection(bool on) => _crash.setCrashlyticsCollectionEnabled(on);

  @override
  void fatalFlutter(FlutterErrorDetails details) =>
      _crash.recordFlutterFatalError(details);

  @override
  void fatal(Object error, StackTrace stack) =>
      _crash.recordError(error, stack, fatal: true);
}

/// Where the person's choice is kept on the phone.
abstract interface class CrashStore {
  bool read();
  void write(bool on);
}

class DeviceCrashStore implements CrashStore {
  static const _key = 'mm_crash_reports';

  @override
  bool read() {
    try {
      return GetStorage().read<bool>(_key) ?? true;
    } catch (_) {
      return true;
    }
  }

  @override
  void write(bool on) {
    try {
      GetStorage().write(_key, on);
    } catch (e) {
      _logger.w('Could not save the crash report choice', error: e);
    }
  }
}

/// Crash reports: a short technical report when the app crashes, so bugs can
/// be fixed. They carry the error, the phone model, the Android version and
/// the app version. They never carry a name, an email, or anything the person
/// wrote, because nothing like that is ever attached (no user id is set, no
/// custom keys, no log lines).
///
/// On by default, off with one switch on Me. Never sent from a debug build.
class CrashReporting {
  CrashReporting({
    required this.store,
    required this.backend,
    this.debug = kDebugMode,
  });

  final CrashStore store;
  final CrashBackend backend;

  /// Debug builds never send anything.
  final bool debug;

  bool get enabled => store.read();

  /// Applies the saved choice. Call once after Firebase starts.
  Future<void> start() => _apply(enabled);

  Future<void> setEnabled(bool on) async {
    store.write(on);
    await _apply(on);
  }

  Future<void> _apply(bool on) async {
    try {
      await backend.setCollection(!debug && on);
    } catch (e) {
      _logger.w('Could not change crash report collection', error: e);
    }
  }

  /// For `FlutterError.onError`: show the error as usual, then report it.
  void onFlutterError(FlutterErrorDetails details) {
    FlutterError.presentError(details);
    if (debug || !enabled) return;
    try {
      backend.fatalFlutter(details);
    } catch (_) {}
  }

  /// For `PlatformDispatcher.onError`. True means the error was handled.
  bool onPlatformError(Object error, StackTrace stack) {
    if (debug) return false;
    if (enabled) {
      try {
        backend.fatal(error, stack);
      } catch (_) {}
    }
    return true;
  }
}

final crashReportingProvider = Provider<CrashReporting>(
  (ref) => CrashReporting(
    store: DeviceCrashStore(),
    backend: FirebaseCrashBackend(),
  ),
);

/// The switch on Me, as a value the screen can watch.
class CrashReportsNotifier extends StateNotifier<bool> {
  CrashReportsNotifier(this._reporting) : super(_reporting.enabled);

  final CrashReporting _reporting;

  Future<void> set(bool on) async {
    state = on;
    await _reporting.setEnabled(on);
  }
}

final crashReportsEnabledProvider =
    StateNotifierProvider<CrashReportsNotifier, bool>(
      (ref) => CrashReportsNotifier(ref.watch(crashReportingProvider)),
    );
