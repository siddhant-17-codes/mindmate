import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/practices/guided_page.dart';
import 'package:mindmate/features/practices/practice_data.dart';
import 'package:mindmate/features/practices/practice_detail_page.dart';
import 'package:mindmate/features/practices/practices_page.dart';
import 'package:mindmate/features/today/today_page.dart';
import 'package:mindmate_core/mindmate_core.dart';

import 'fakes.dart';

class _Theme implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

class _Store implements CheckinStore {
  _Store(this.items);
  final List<Checkin> items;
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value(items);
  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {}
}

final _now = DateTime(2026, 12, 12, 10, 0);
const _today = '2026-12-12';

Finder _moon(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

void main() {
  late FakeSteps steps;
  late FakeSessions sessions;

  setUp(() {
    steps = FakeSteps();
    sessions = FakeSessions();
  });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    List<Checkin> checkins = const [],
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme()),
          checkinStoreProvider.overrideWithValue(_Store(checkins)),
          firstNameProvider.overrideWith((ref) => Stream.value('Siddhant')),
          ...dataOverrides(now: _now, steps: steps, sessions: sessions),
        ],
        child: MaterialApp(home: page),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  group("Today's step", () {
    testWidgets('shows a step that can be marked done or swapped', (
      tester,
    ) async {
      await show(tester, TodayPage(now: _now));
      final first = stepFor(_today);
      expect(find.text("TODAY'S STEP"), findsOneWidget);
      expect(find.text(first), findsOneWidget);

      await tester.tap(find.byTooltip('Another step'));
      await tester.pumpAndSettle();
      expect(find.text(stepFor(_today, swaps: 1)), findsOneWidget);
      expect(steps.saved, isEmpty);

      await tester.ensureVisible(find.text('Mark done'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark done'));
      await tester.pumpAndSettle();
      final (day, step, isNew) = steps.saved.single;
      expect(day, _today);
      expect(step.title, stepFor(_today, swaps: 1));
      expect(step.done, isTrue);
      expect(isNew, isTrue);
    });

    testWidgets('a heavy day gets a gentle step', (tester) async {
      await show(
        tester,
        TodayPage(now: _now),
        checkins: const [Checkin(day: _today, mood: 1)],
      );
      expect(find.text(stepFor(_today, mood: 1)), findsOneWidget);
    });

    testWidgets('a saved, done step shows as done', (tester) async {
      steps.byDay[_today] = const SavedStep(title: 'Stretch', done: true);
      await show(tester, TodayPage(now: _now));
      expect(find.text('Stretch'), findsOneWidget);
      expect(find.text('Done · undo'), findsOneWidget);
      expect(find.byTooltip('Another step'), findsNothing);
    });
  });

  group('Practices', () {
    testWidgets('suggests calm breathing and filters by goal', (tester) async {
      await show(tester, PracticesPage(now: _now));
      expect(find.text('TWO MINUTES TO SETTLE'), findsOneWidget);
      expect(find.text('Calm breathing'), findsWidgets);
      expect(find.text('Plank pose'), findsOneWidget);

      await tester.tap(find.text('Sleep'));
      await tester.pumpAndSettle();
      expect(find.text('Unplug from screens'), findsOneWidget);
      expect(find.text('Plank pose'), findsNothing);
    });

    testWidgets('what has helped is featured and marked', (tester) async {
      sessions.items.addAll([
        for (var i = 0; i < 3; i++)
          const PracticeSession('walk', moodBefore: 2, moodAfter: 4),
      ]);
      await show(tester, PracticesPage(now: _now));
      expect(find.text('LIFTED YOUR MOOD 3 TIMES'), findsOneWidget);
      expect(find.text('Take a walk'), findsWidgets);
      expect(find.text('Lifted your mood 3 times'), findsOneWidget);
    });

    testWidgets('a pose shows its steps and saves how it went', (tester) async {
      await show(
        tester,
        PracticeDetailPage(practice: practiceById('child_pose')!),
      );
      expect(find.text("Child's pose"), findsOneWidget);
      expect(find.text('Balasana · Calm · 3 min'), findsOneWidget);
      expect(find.text('Breathe deeply and relax your body.'), findsOneWidget);
      expect(find.text(yogaCaution), findsOneWidget);

      await tester.tap(_moon('Low').first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('I did this'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('I did this'));
      await tester.pumpAndSettle();
      expect(find.text('Well done.'), findsOneWidget);
      await tester.tap(_moon('Good').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final s = sessions.added.single;
      expect(s.tool, 'child_pose');
      expect(s.moodBefore, 2);
      expect(s.moodAfter, 4);
    });

    testWidgets('guided breathing moves through the phases', (tester) async {
      await show(
        tester,
        GuidedPage(practice: practiceById('breathing')!),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(find.text('Breathe in'), findsOneWidget);
      expect(find.text('1:12 left'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Hold'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Breathe out'), findsOneWidget);

      await tester.tap(find.text('Finish now'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      final s = sessions.added.single;
      expect(s.tool, 'breathing');
      expect(s.moodAfter, isNull);
    });
  });
}
