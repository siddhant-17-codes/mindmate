import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mindmate/app/app_info.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/circle/check_on_me.dart' show launcherProvider;
import 'package:mindmate/features/me/about_mindmate_sheet.dart';
import 'package:mindmate/services/update_check.dart';
import 'package:mindmate/ui/notify.dart';

class _Theme implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

UpdateChecker _checker(int status, Object? body, {String current = '1.0.0'}) =>
    UpdateChecker(
      current: current,
      client: MockClient(
        (_) async => http.Response(
          body is String ? body : jsonEncode(body),
          status,
        ),
      ),
    );

void main() {
  test('the version in the app matches pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    final name = line.split(':')[1].trim().split('+').first;
    expect(appVersion, name);
  });

  group('versions', () {
    test('parse', () {
      expect(parseVersion('v1.2.3'), [1, 2, 3]);
      expect(parseVersion('1.10.0+4'), [1, 10, 0]);
      expect(parseVersion('2.0.0-beta'), [2, 0, 0]);
      expect(parseVersion('latest'), isNull);
    });

    test('compare as numbers, not text', () {
      expect(isNewer('v1.10.0', '1.9.0'), isTrue);
      expect(isNewer('1.0.1', '1.0.0'), isTrue);
      expect(isNewer('1.0.0', '1.0.0'), isFalse);
      expect(isNewer('0.9.9', '1.0.0'), isFalse);
      expect(isNewer('junk', '1.0.0'), isFalse);
    });
  });

  group('UpdateChecker', () {
    test('a newer release is offered, on github.com only', () async {
      final r = await _checker(200, {
        'tag_name': 'v1.1.0',
        'html_url': 'https://github.com/siddhant-17-codes/mindmate/releases/tag/v1.1.0',
      }).check();
      expect(r, isA<UpdateAvailable>());
      expect((r as UpdateAvailable).version, '1.1.0');
      expect(r.url.host, 'github.com');
    });

    test('a link to anywhere else is replaced by the releases page', () async {
      final r = await _checker(200, {
        'tag_name': 'v1.1.0',
        'html_url': 'https://evil.example/download',
      }).check();
      expect((r as UpdateAvailable).url.toString(), releasesPage);
    });

    test('the same or an older release is up to date', () async {
      expect(await _checker(200, {'tag_name': 'v1.0.0'}).check(), isA<UpToDate>());
      expect(await _checker(200, {'tag_name': 'v0.9.0'}).check(), isA<UpToDate>());
    });

    test('no release yet is up to date', () async {
      expect(await _checker(404, {'message': 'Not Found'}).check(), isA<UpToDate>());
    });

    test('errors and nonsense are unknown, never a crash', () async {
      expect(await _checker(500, 'oops').check(), isA<UpdateUnknown>());
      expect(await _checker(200, 'not json').check(), isA<UpdateUnknown>());
      expect(await _checker(200, {'tag_name': 5}).check(), isA<UpdateUnknown>());
      final failing = UpdateChecker(
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      expect(await failing.check(), isA<UpdateUnknown>());
    });
  });

  testWidgets('the About row tells you and opens the download page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final opened = <Uri>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme()),
          updateCheckerProvider.overrideWithValue(
            _checker(200, {
              'tag_name': 'v1.2.0',
              'html_url': 'https://github.com/siddhant-17-codes/mindmate/releases/tag/v1.2.0',
            }),
          ),
          launcherProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
        ],
        child: MaterialApp(
          navigatorKey: rootNavigatorKey,
          theme: MmTheme.night(),
          home: const Scaffold(body: AboutMindMateSheet()),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle();
    expect(find.text('MindMate 1.2.0 is out'), findsOneWidget);
    expect(find.byKey(const Key('update-status')), findsOneWidget);
    await tester.tap(find.text('Open the download page'));
    await tester.pumpAndSettle();
    expect(opened.single.host, 'github.com');
  });

  testWidgets('an up-to-date answer stays on the row', (tester) async {
    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme()),
          updateCheckerProvider.overrideWithValue(_checker(404, {})),
        ],
        child: MaterialApp(
          navigatorKey: rootNavigatorKey,
          theme: MmTheme.night(),
          home: const Scaffold(body: AboutMindMateSheet()),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle(const Duration(seconds: 10));
    expect(find.textContaining('You are up to date'), findsOneWidget);
  });
}
