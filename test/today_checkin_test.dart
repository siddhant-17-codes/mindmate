import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_page.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/pattern/pattern_page.dart';
import 'package:mindmate/features/shell/dock.dart';
import 'package:mindmate/features/shell/main_shell.dart';
import 'package:mindmate/features/today/today_page.dart';
import 'package:mindmate/widgets/help_card.dart';
import 'package:mindmate_core/mindmate_core.dart';

import 'fakes.dart';

class _Theme implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

class _Store implements CheckinStore {
  _Store([List<Checkin>? start]) : items = [...?start];

  final List<Checkin> items;
  final saved = <(Checkin, bool)>[];
  bool fail = false;

  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value(items);

  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {
    if (fail) throw Exception('offline');
    saved.add((checkin, isNew));
  }
}

final _now = DateTime(2026, 12, 12, 9, 5);
String _ago(int days) => checkinDay(_now.subtract(Duration(days: days)));

void main() {
  late _Store store;

  setUp(() => store = _Store());

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme()),
          checkinStoreProvider.overrideWithValue(store),
          ...dataOverrides(now: _now),
          firstNameProvider.overrideWith((ref) => Stream.value('Siddhant')),
          safetyRulesProvider.overrideWith(
            (ref) async => SafetyRules(
              crisis: const ['want to die'],
              elevated: const [],
              negated: const [],
              idioms: const [],
            ),
          ),
        ],
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Today', () {
    testWidgets('asks for a check-in and greets by name', (tester) async {
      await show(tester, TodayPage(now: _now));
      expect(find.text('Good morning,\nSiddhant'), findsOneWidget);
      expect(find.text('Saturday, 12 December · 9:05 am'), findsOneWidget);
      expect(find.text("How's your sky today?"), findsOneWidget);
      for (final name in moodNames) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.text('Talk to Irene'), findsOneWidget);
      expect(find.text('Mood and worry check'), findsOneWidget);
      expect(find.text('Help'), findsOneWidget);
    });

    testWidgets('shows today\'s sky and the mirror once checked in', (
      tester,
    ) async {
      store.items.addAll([
        Checkin(day: _ago(1), mood: 3),
        Checkin(day: _ago(0), mood: 4),
      ]);
      await show(tester, TodayPage(now: _now));
      expect(find.text("How's your sky today?"), findsNothing);
      expect(find.text("TODAY'S SKY"), findsOneWidget);
      expect(find.text('Good'), findsOneWidget);
      expect(find.text('Check-in saved.'), findsOneWidget);
      expect(
        find.text('5 more check-ins until your first pattern.'),
        findsOneWidget,
      );
      expect(find.text('Edit'), findsOneWidget);
    });

    testWidgets('Help opens the helpline', (tester) async {
      await show(tester, TodayPage(now: _now));
      await tester.tap(find.text('Help'));
      await tester.pumpAndSettle();
      expect(find.byType(HelpCard), findsOneWidget);
    });

    test('greeting follows the time of day', () {
      expect(greetingFor(DateTime(2026, 1, 1, 6)), 'Good morning');
      expect(greetingFor(DateTime(2026, 1, 1, 13)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 1, 1, 22)), 'Good evening');
      expect(greetingFor(DateTime(2026, 1, 1, 2)), 'Good evening');
    });
  });

  group('Check-in', () {
    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    testWidgets('saves mood, sleep and tags, then shows the mirror', (
      tester,
    ) async {
      await show(tester, CheckinPage(initialMood: 2, now: _now));
      expect(find.text('Low'), findsOneWidget);
      expect(find.text('Check-in · day 1'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Bright'));
      await tester.pumpAndSettle();
      expect(find.text('Bright'), findsOneWidget);

      await tapText(tester, '<5h');
      await tapText(tester, 'Exams');
      await tapText(tester, 'Save check-in');

      expect(store.saved, hasLength(1));
      final (saved, isNew) = store.saved.single;
      expect(isNew, isTrue);
      expect(saved.day, '2026-12-12');
      expect(saved.mood, 5);
      expect(saved.sleepHours, 4.5);
      expect(saved.tags, ['exams']);
      expect(saved.energy, isNull);

      expect(find.text('SAVED'), findsOneWidget);
      expect(find.text('First check-in saved.'), findsOneWidget);
      expect(
        find.text('6 more check-ins until your first pattern.'),
        findsOneWidget,
      );
      expect(find.byType(HelpCard), findsNothing);
      expect(find.text('Back to Today'), findsOneWidget);
    });

    testWidgets('a worrying note shows the helpline first', (tester) async {
      await show(tester, CheckinPage(initialMood: 1, now: _now));
      await tapText(tester, '+ Note');
      await tester.enterText(find.byType(TextField), 'I want to die');
      await tapText(tester, 'Save check-in');
      expect(store.saved.single.$1.note, 'I want to die');
      expect(find.byType(HelpCard), findsOneWidget);
    });

    testWidgets('editing today keeps it one check-in', (tester) async {
      final today = Checkin(
        day: _ago(0),
        mood: 3,
        energy: 4,
        sleepHours: 7.5,
        tags: const ['work'],
      );
      store.items.add(today);
      await show(tester, CheckinPage(editing: today, now: _now));
      expect(find.text('Okay'), findsOneWidget);
      expect(find.text('Good'), findsOneWidget); // energy 4
      await tapText(tester, 'Save check-in');
      final (saved, isNew) = store.saved.single;
      expect(isNew, isFalse);
      expect(saved.energy, 4);
      expect(saved.sleepHours, 7.5);
      expect(saved.tags, ['work']);
    });

    testWidgets('a failed save says so and keeps the form', (tester) async {
      store.fail = true;
      await show(tester, CheckinPage(initialMood: 3, now: _now));
      await tapText(tester, 'Save check-in');
      expect(
        find.text('Could not save your check-in. Try again in a moment.'),
        findsOneWidget,
      );
      expect(find.text('Save check-in'), findsOneWidget);
    });
  });

  testWidgets('Pattern counts down to the first pattern', (tester) async {
    store.items.addAll([
      Checkin(day: _ago(2), mood: 2, sleepHours: 5.5),
      Checkin(day: _ago(0), mood: 4, sleepHours: 7.5),
    ]);
    await show(tester, Scaffold(body: PatternPage(now: _now)));
    expect(find.text('5 more check-ins until your first pattern.'), findsOneWidget);
    expect(find.text('Mood calendar'), findsOneWidget);
    expect(find.text('6.5 h'), findsOneWidget);
    expect(find.text('Okay'), findsOneWidget);
  });

  testWidgets('the dock switches tabs', (tester) async {
    await show(
      tester,
      const MainShell(
        pages: {
          DockTab.today: Text('today page'),
          DockTab.pattern: Text('pattern page'),
          DockTab.practices: Text('practices page'),
          DockTab.me: Text('me page'),
        },
      ),
    );
    int index() => tester.widget<IndexedStack>(find.byType(IndexedStack)).index!;
    expect(index(), 0);
    await tester.tap(find.text('Pattern'));
    await tester.pumpAndSettle();
    expect(index(), 1);
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(index(), 3);
    expect(find.bySemanticsLabel('Talk to Irene'), findsOneWidget);
  });
}
