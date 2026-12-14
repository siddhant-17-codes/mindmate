import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/clock.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/me/me_page.dart';
import 'package:mindmate/features/today/today_page.dart';
import 'package:mindmate/widgets/help_card.dart';
import 'package:mindmate_core/mindmate_core.dart';

import 'fakes.dart';

class _Theme implements ThemeModeStore {
  String? value;
  @override
  String? read() => value;
  @override
  void write(String v) => value = v;
}

class _Store implements CheckinStore {
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value([
    const Checkin(day: '2026-12-10', mood: 3),
    const Checkin(day: '2026-12-11', mood: 4),
  ]);

  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {}
}

void main() {
  test('the clock ticks at each new minute, without drifting', () {
    fakeAsync((async) {
      var t = DateTime(2026, 12, 12, 9, 21, 40);
      final ticks = <DateTime>[];
      final sub = minuteClock(now: () => t).listen(ticks.add);
      async.flushMicrotasks();
      expect(ticks, [DateTime(2026, 12, 12, 9, 21, 40)]);

      // 20 s later the minute turns.
      async.elapse(const Duration(seconds: 19));
      expect(ticks, hasLength(1));
      t = DateTime(2026, 12, 12, 9, 22);
      async.elapse(const Duration(seconds: 1));
      expect(ticks.last, DateTime(2026, 12, 12, 9, 22));

      // The next tick waits a whole minute.
      t = DateTime(2026, 12, 12, 9, 23, 0, 5);
      async.elapse(const Duration(minutes: 1));
      expect(ticks, hasLength(3));
      expect(ticks.last.minute, 23);

      sub.cancel();
      async.elapse(const Duration(minutes: 5));
      expect(ticks, hasLength(3));
      expect(async.pendingTimers, isEmpty);
    });
  });

  testWidgets('Today shows the time the clock gives', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme()),
          checkinStoreProvider.overrideWithValue(_Store()),
          firstNameProvider.overrideWith((ref) => Stream.value(null)),
          ...dataOverrides(now: DateTime(2026, 12, 12, 21, 23)),
        ],
        child: const MaterialApp(home: TodayPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saturday, 12 December · 9:23 pm'), findsOneWidget);
    expect(find.text('Quiet evening.'), findsOneWidget);
  });

  group('Me', () {
    late _Theme theme;
    late List<String> taps;

    Future<void> show(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      Future<void> Function() record(String what) =>
          () async => taps.add(what);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            themeModeStoreProvider.overrideWithValue(theme),
            checkinStoreProvider.overrideWithValue(_Store()),
            firstNameProvider.overrideWith((ref) => Stream.value('Siddhant')),
            emailProvider.overrideWithValue('sid@example.com'),
            ...dataOverrides(now: DateTime(2026, 12, 12, 10)),
            meActionsProvider.overrideWithValue(
              MeActions(
                exportData: record('export'),
                deleteAccount: record('delete'),
                signOut: record('signout'),
              ),
            ),
          ],
          child: const MaterialApp(home: MePage()),
        ),
      );
      await tester.pumpAndSettle();
    }

    setUp(() {
      theme = _Theme();
      taps = [];
    });

    testWidgets('shows who you are, help and your data', (tester) async {
      await show(tester);
      expect(find.text('Siddhant'), findsOneWidget);
      expect(find.text('S'), findsOneWidget);
      expect(find.text('sid@example.com'), findsOneWidget);
      expect(find.text('2 check-ins in the last 3 months'), findsOneWidget);
      expect(find.byType(HelpCard), findsOneWidget);
      expect(find.text('Emergency 112'), findsOneWidget);
    });

    testWidgets('appearance switches and is remembered', (tester) async {
      await show(tester);
      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(theme.value, 'day');
      expect(
        Theme.of(tester.element(find.text('Appearance'))).brightness,
        Brightness.light,
      );
      await tester.tap(find.text('Auto'));
      await tester.pumpAndSettle();
      expect(theme.value, 'system');
    });

    testWidgets('export, delete and sign out call their actions', (
      tester,
    ) async {
      await show(tester);
      for (final label in ['Export my data', 'Delete my account', 'Sign out']) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(taps, ['export', 'delete', 'signout']);
    });
  });
}
