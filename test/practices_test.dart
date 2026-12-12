import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/practices/breathing_page.dart';
import 'package:mindmate/features/practices/move_page.dart';
import 'package:mindmate/features/practices/plan_page.dart';
import 'package:mindmate/features/practices/practice_data.dart';
import 'package:mindmate/features/practices/practices_page.dart';
import 'package:mindmate/features/practices/quiet_page.dart';
import 'package:mindmate/features/practices/small_act_page.dart';
import 'package:mindmate/features/practices/sound_page.dart';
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

final _now = DateTime(2026, 12, 12, 15, 0);
const _today = '2026-12-12';

void main() {
  late FakeSteps steps;
  late FakeSessions sessions;
  late FakeSound sound;

  setUp(() {
    steps = FakeSteps();
    sessions = FakeSessions();
    sound = FakeSound();
  });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    List<Checkin> checkins = const [],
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
          ...dataOverrides(
            now: _now,
            steps: steps,
            sessions: sessions,
            sound: sound,
          ),
        ],
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens [page] from a button, so it can pop back with a result.
  Future<void> showPushed(
    WidgetTester tester,
    Widget page, {
    List<Checkin> checkins = const [],
  }) async {
    await show(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => page)),
          child: const Text('open'),
        ),
      ),
      checkins: checkins,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// Starts a timed session: taps [f] and lets one frame pass, without
  /// settling (settling would run the whole session).
  Future<void> start(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pump();
  }

  Future<void> tapVisible(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  group("Today's step", () {
    testWidgets('shows a step that can be marked done or swapped', (
      tester,
    ) async {
      await show(tester, TodayPage(now: _now));
      expect(find.text("TODAY'S STEP"), findsOneWidget);
      expect(find.text(stepFor(_today)), findsOneWidget);

      await tester.tap(find.byTooltip('Another step'));
      await tester.pumpAndSettle();
      expect(find.text(stepFor(_today, swaps: 1)), findsOneWidget);
      expect(steps.saved, isEmpty);

      await tapVisible(tester, find.text('Mark done'));
      final (day, step, isNew) = steps.saved.single;
      expect(day, _today);
      expect(step.title, stepFor(_today, swaps: 1));
      expect(step.done, isTrue);
      expect(isNew, isTrue);
    });

    testWidgets('a step can be picked from the list or written', (
      tester,
    ) async {
      await show(tester, TodayPage(now: _now));
      final pick = stepFor(_today) == 'Make your bed'
          ? 'Wash the dishes before you sleep'
          : 'Make your bed';
      await tapVisible(tester, find.text('Pick or write one'));
      expect(find.text("Choose today's step"), findsOneWidget);
      expect(find.text('MOVE'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(pick),
        200,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text(pick));
      await tester.pumpAndSettle();
      expect(steps.saved.single.$2.title, pick);

      await tapVisible(tester, find.text('Pick or write one'));
      await tester.enterText(find.byType(TextField), '  Call Nani  ');
      await tester.tap(find.byTooltip('Use my step'));
      await tester.pumpAndSettle();
      expect(steps.saved.last.$2.title, 'Call Nani');
      expect(steps.saved.last.$2.done, isFalse);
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
      expect(find.text('Pick or write one'), findsNothing);
    });
  });

  group('Practices tab', () {
    testWidgets('feel plans first, then a pick, then the sections', (
      tester,
    ) async {
      await show(tester, PracticesPage(now: _now));
      expect(find.text('HOW DO YOU WANT TO FEEL?'), findsOneWidget);
      for (final p in feelPlans) {
        expect(find.text(p.label), findsOneWidget);
      }
      expect(
        find.text('PICKED FOR YOU · THREE MINUTES TO SETTLE'),
        findsOneWidget,
      );
      for (final s in PracticeSection.values) {
        await tester.scrollUntilVisible(
          find.text(s.title),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(s.title), findsOneWidget);
      }
      expect(find.text('Take a walk'), findsOneWidget);
    });

    testWidgets('what has helped is picked and marked', (tester) async {
      sessions.items.addAll([
        for (var i = 0; i < 3; i++)
          const PracticeSession('calm_sigh', change: 1),
        const PracticeSession('calm_sigh', change: 0),
      ]);
      await show(tester, PracticesPage(now: _now));
      expect(
        find.text('PICKED FOR YOU · HELPED YOU 3 TIMES'),
        findsOneWidget,
      );
      expect(find.text('Helped you 3 times'), findsOneWidget);
    });

    testWidgets('a feel plan lists its steps in order', (tester) async {
      await show(tester, PlanPage(plan: feelPlan(PracticeGoal.sleep)));
      expect(find.text('Wind down for sleep'), findsOneWidget);
      expect(find.text('Slow breathing'), findsOneWidget);
      expect(find.text('Wind-down flow'), findsOneWidget);
      expect(find.text('Rain'), findsOneWidget);
      expect(find.text('Start with Slow breathing'), findsOneWidget);
    });
  });

  group('Breathing', () {
    testWidgets('explains why, follows the pattern, asks how it went', (
      tester,
    ) async {
      await showPushed(
        tester,
        BreathingPage(practice: practiceById('calm_sigh')!),
        checkins: const [Checkin(day: _today, mood: 2)],
      );
      expect(find.text('Why this works'), findsOneWidget);
      expect(find.textContaining('Balban'), findsOneWidget);
      expect(find.text('2 in · 1 more · 6 out · 6.7 breaths a minute'),
          findsOneWidget);

      await tapVisible(tester, find.text('Easier'));
      expect(find.textContaining('1.5 in'), findsOneWidget);
      await tapVisible(tester, find.text('Normal'));

      await start(tester, find.text('Start'));
      expect(find.text('Breathe in through your nose'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2200));
      expect(find.text('A little more air'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Slowly out through your mouth'), findsOneWidget);

      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(find.text('Compared to before, how do you feel?'), findsOneWidget);
      await tester.tap(find.text('Better'));
      await tester.pumpAndSettle();
      final s = sessions.added.single;
      expect(s.tool, 'calm_sigh');
      expect(s.change, 1);
      expect(s.moodBefore, 2);
      expect(sessions.seconds.single, inInclusiveRange(3, 4));
      expect(find.text('open'), findsOneWidget); // back where it started
    });

    testWidgets('switching pattern saves under that pattern', (tester) async {
      await showPushed(
        tester,
        BreathingPage(practice: practiceById('calm_sigh')!),
      );
      await tapVisible(tester, find.text('Box breathing'));
      expect(find.text('Harder'), findsOneWidget);
      await tapVisible(tester, find.text('Rain'));
      await start(tester, find.text('Start'));
      expect(sound.calls, contains('loop rain'));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Hold gently'), findsOneWidget);
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(sessions.added.single.tool, 'box_breathing');
      expect(sessions.added.single.change, isNull);
      expect(sound.calls, containsAllInOrder(['loop rain', 'stop', 'chime']));
    });
  });

  group('Move', () {
    test('a pose on both sides is split in two', () {
      final segs = segmentsFor(practiceById('warrior_pose')!);
      expect(segs.map((s) => s.side), ['Right side', 'Left side']);
      expect(segs.fold(0, (a, s) => a + s.seconds), 60);
      final flow = segmentsFor(practiceById('wind_down')!);
      expect(flow, hasLength(7)); // the twist counts twice
    });

    testWidgets('a pose shows how to do it, then plays with a timer', (
      tester,
    ) async {
      await showPushed(
        tester,
        MovePage(practice: practiceById('warrior_pose')!),
      );
      expect(find.text('Warrior I'), findsOneWidget);
      expect(find.text('Virabhadrasana I'), findsOneWidget);
      expect(find.text('How to do it'), findsOneWidget);
      expect(find.text(yogaCaution), findsOneWidget);

      await tester.tap(find.text('Start · 1 min'));
      await tester.pump();
      expect(find.text('Right side'), findsOneWidget);
      expect(find.text('Next: switch sides'), findsOneWidget);
      await tester.pump(const Duration(seconds: 31));
      expect(find.text('Left side'), findsOneWidget);
      expect(find.text('Last pose. Breathe slowly.'), findsOneWidget);
      expect(sound.calls.where((c) => c == 'chime').length, 2);

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(find.text('Compared to before, how do you feel?'), findsOneWidget);
      await tester.tap(find.text('Same'));
      await tester.pumpAndSettle();
      expect(sessions.added.single.tool, 'warrior_pose');
      expect(sessions.added.single.change, 0);
    });

    testWidgets('a flow lists its poses and can skip ahead', (tester) async {
      await showPushed(
        tester,
        MovePage(practice: practiceById('desk_reset')!),
      );
      expect(find.text('The flow'), findsOneWidget);
      expect(find.text('Eagle pose'), findsOneWidget);
      await start(tester, find.text('Start flow'));
      expect(find.text('Next: Eagle pose'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('Eagle pose'), findsOneWidget);
      expect(find.text('Right side'), findsOneWidget);
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(sessions.added.single.tool, 'desk_reset');
    });
  });

  group('Listen and rest', () {
    testWidgets('a sound loops, can switch, and fades out on its timer', (
      tester,
    ) async {
      await showPushed(
        tester,
        SoundPage(practice: practiceById('sound_rain')!),
      );
      await tapVisible(tester, find.text('10 min'));
      await tester.tap(find.bySemanticsLabel('Play'));
      await tester.pump();
      expect(sound.calls, ['loop rain']);
      expect(find.text('Stops in 10:00'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Ocean waves'));
      await tester.pump();
      expect(sound.calls.last, 'loop ocean');

      await tester.pump(const Duration(minutes: 10, seconds: 1));
      await tester.pumpAndSettle();
      expect(sound.calls.last, 'stop');
      expect(find.text('Sleep well.'), findsOneWidget);
      // Saved quietly, without asking: you may be asleep.
      expect(find.text('Compared to before, how do you feel?'), findsNothing);
      expect(sessions.added.single.tool, 'sound_ocean');
      expect(sessions.seconds.single, 600);
    });

    testWidgets('quiet minutes ring a bowl at the start and end', (
      tester,
    ) async {
      await showPushed(tester, QuietPage(practice: practiceById('quiet')!));
      await tapVisible(tester, find.text('1 min'));
      await start(tester, find.text('Start'));
      expect(sound.calls, ['chime', 'loop bowls']);
      expect(find.text(quietPrompts.first), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
      expect(sound.calls, ['chime', 'loop bowls', 'stop', 'chime']);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(sessions.added.single.tool, 'quiet');
    });

    testWidgets('a small act has no timer, just "I did this"', (tester) async {
      await showPushed(
        tester,
        SmallActPage(practice: practiceById('hydrate')!),
      );
      expect(find.text('How to do it'), findsOneWidget);
      await tester.tap(find.text('I did this'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Better'));
      await tester.pumpAndSettle();
      expect(sessions.added.single.tool, 'hydrate');
      expect(sessions.added.single.change, 1);
    });
  });
}
