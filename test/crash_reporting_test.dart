import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/me/crash_reports_sheet.dart';
import 'package:mindmate/services/crash_reporting.dart';

class _Backend implements CrashBackend {
  final collection = <bool>[];
  final flutterErrors = <FlutterErrorDetails>[];
  final fatals = <Object>[];

  @override
  Future<void> setCollection(bool on) async => collection.add(on);

  @override
  void fatalFlutter(FlutterErrorDetails details) => flutterErrors.add(details);

  @override
  void fatal(Object error, StackTrace stack) => fatals.add(error);
}

class _Store implements CrashStore {
  _Store([this.value = true]);
  bool value;
  @override
  bool read() => value;
  @override
  void write(bool on) => value = on;
}

class _Theme implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

void main() {
  group('CrashReporting', () {
    late _Backend backend;
    late _Store store;

    CrashReporting make({bool debug = false}) =>
        CrashReporting(store: store, backend: backend, debug: debug);

    setUp(() {
      backend = _Backend();
      store = _Store();
    });

    test('starts on in a release build and applies the saved choice', () async {
      await make().start();
      expect(backend.collection, [true]);
      store.value = false;
      await make().start();
      expect(backend.collection, [true, false]);
    });

    test('a debug build never collects, whatever the choice', () async {
      await make(debug: true).start();
      expect(backend.collection, [false]);
    });

    test('turning it off is saved and stops collection', () async {
      final crash = make();
      await crash.setEnabled(false);
      expect(store.value, isFalse);
      expect(backend.collection, [false]);
      expect(crash.onPlatformError(StateError('x'), StackTrace.empty), isTrue);
      expect(backend.fatals, isEmpty);
    });

    test('errors are recorded while it is on', () {
      final crash = make();
      expect(crash.onPlatformError(StateError('boom'), StackTrace.empty), isTrue);
      expect(backend.fatals, hasLength(1));
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (_) {};
      addTearDown(() => FlutterError.onError = oldHandler);
      crash.onFlutterError(FlutterErrorDetails(exception: StateError('ui')));
      expect(backend.flutterErrors, hasLength(1));
    });

    test('a debug build leaves errors to the console', () {
      final crash = make(debug: true);
      expect(crash.onPlatformError(StateError('boom'), StackTrace.empty), isFalse);
      expect(backend.fatals, isEmpty);
    });
  });

  testWidgets('the sheet shows the choice and flips it', (tester) async {
    final backend = _Backend();
    final store = _Store();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme()),
          crashReportingProvider.overrideWithValue(
            CrashReporting(store: store, backend: backend, debug: false),
          ),
        ],
        child: MaterialApp(theme: MmTheme.night(), home: const CrashReportsSheet()),
      ),
    );
    expect(find.text('Crash reports'), findsOneWidget);
    expect(find.textContaining('never includes your name'), findsOneWidget);
    await tester.tap(find.byKey(const Key('crash-switch')));
    await tester.pumpAndSettle();
    expect(store.value, isFalse);
    expect(backend.collection, [false]);
  });
}
