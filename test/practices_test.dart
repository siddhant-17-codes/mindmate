import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/practices/audio.dart';
import 'package:mindmate/features/practices/breathing_page.dart';
import 'package:mindmate/features/practices/moment_page.dart';
import 'package:mindmate/features/practices/move_page.dart';
import 'package:mindmate/features/practices/music_widgets.dart';
import 'package:mindmate/features/practices/practice_data.dart';
import 'package:mindmate/features/practices/practices_page.dart';
import 'package:mindmate/features/practices/quiet_page.dart';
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

/// A page that starts a sound as it opens and stops it as it closes, the way
/// the Move and Quiet pages do. Both happen while the widget tree is busy.
class _SoundWhileBusy extends ConsumerStatefulWidget {
  const _SoundWhileBusy();
  @override
  ConsumerState<_SoundWhileBusy> createState() => _SoundWhileBusyState();
}

class _SoundWhileBusyState extends ConsumerState<_SoundWhileBusy> {
  late final SoundPlayer _player;

  @override
  void initState() {
    super.initState();
    _player = ref.read(soundPlayerProvider);
    _player.loop('rain');
  }

  @override
  void dispose() {
    _player.stop(fade: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Text('busy');
}

void main() {
  late FakeSteps steps;
  late FakeSessions sessions;
  late FakeAudio audio;
  late FakeJournal journal;

  setUp(() {
    steps = FakeSteps();
    sessions = FakeSessions();
    audio = FakeAudio();
    journal = FakeJournal();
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
            audio: audio,
            journal: journal,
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

  /// Opens [page], which starts running at once, without settling (that
  /// would run the whole session).
  Future<void> pushRunning(WidgetTester tester, Widget page) async {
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
    );
    await tester.tap(find.text('open'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Starts a timed session: taps [f] and lets one frame pass, without
  /// settling (settling would run the whole session).
  Future<void> start(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pump();
  }

  /// Plays the track in the middle of the music carousel. (The carousel is
  /// scrolled into view by itself: `ensureVisible` on a track would also
  /// slide the carousel sideways.)
  Future<void> playMiddleTrack(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('music-carousel')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tracks[0].title));
    await tester.pumpAndSettle();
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

  /// Ends the test with no timers left running.
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  group('Practices tab', () {
    testWidgets('starts with real moments; the hour picks one', (tester) async {
      await show(tester, PracticesPage(now: _now));
      expect(find.text("What's happening right now?"), findsOneWidget);
      for (final m in moments) {
        expect(find.text(m.title), findsOneWidget, reason: m.id);
      }
      // 3 pm: a working hour.
      expect(find.text('Now · ${momentById('cant_focus')!.durationLabel}'),
          findsOneWidget);
      expect(find.textContaining('Still learning'), findsOneWidget);
      expect(find.text('Moonlit piano'), findsOneWidget);
      expect(find.text('Calm sigh'), findsOneWidget);
    });

    testWidgets('what worked shows first among practices', (tester) async {
      sessions.items.addAll([
        for (var i = 0; i < 3; i++)
          const PracticeSession('moment_angry', change: 1),
        for (var i = 0; i < 3; i++) const PracticeSession('cobra', change: 0),
      ]);
      await show(tester, PracticesPage(now: _now));
      expect(find.text('You felt better 3 times'), findsOneWidget);
      expect(find.text('Cobra'), findsNothing);
    });

    testWidgets('a track plays and opens the player', (tester) async {
      await show(tester, PracticesPage(now: _now));
      await playMiddleTrack(tester);
      expect(audio.calls, contains('music music/moonlit_piano.m4a'));
      expect(find.byType(NowPlayingPage), findsOneWidget);
      expect(find.text('Now playing'), findsOneWidget);

      await tester.tap(find.byTooltip('Next'));
      await tester.pump();
      expect(audio.calls.last, 'music music/${tracks[1].id}.m4a');

      await tapVisible(tester, find.text('Rain').first);
      expect(audio.calls, contains('layer sounds/rain.m4a'));
      await tapVisible(tester, find.text('30 min'));
      expect(find.textContaining('left'), findsWidgets);
      await leave(tester);
    });

    testWidgets('the next track plays when one ends', (tester) async {
      await show(tester, PracticesPage(now: _now));
      await playMiddleTrack(tester);
      audio.complete();
      await tester.pump();
      expect(audio.calls.last, 'music music/${tracks[1].id}.m4a');
      await leave(tester);
    });

    testWidgets('a nature sound plays on its own', (tester) async {
      await show(tester, PracticesPage(now: _now));
      await tapVisible(tester, find.text('Ocean'));
      expect(audio.calls.last, 'layer sounds/ocean.m4a');
      await tapVisible(tester, find.text('Ocean'));
      expect(audio.calls.last, 'stop layer');
    });
  });

  group('Moments', () {
    testWidgets('mind racing: write, then breathe, then rate it', (
      tester,
    ) async {
      await showPushed(tester, MomentPage(moment: momentById('mind_racing')!));
      expect(find.text(momentById('mind_racing')!.intro), findsOneWidget);
      expect(find.text('Empty your head'), findsOneWidget);
      await start(tester, find.text('Begin · 4 min'));
      expect(audio.calls, contains('music music/rainy_window.m4a'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('TAKE YOUR TIME'), findsOneWidget);

      // Writing waits for the person.
      await tester.pump(const Duration(minutes: 5));
      expect(find.text('Empty your head'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'exam, rent, mum');
      await tester.tap(find.text('Done, next step'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(journal.added, ['exam, rent, mum']);
      expect(find.text('Now slow your breath'), findsOneWidget);

      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Better'));
      await tester.pumpAndSettle();
      expect(sessions.added.single.tool, 'moment_mind_racing');
      expect(sessions.added.single.change, 1);
      await leave(tester);
    });

    testWidgets('panic starts at once, with help a tap away', (tester) async {
      await pushRunning(tester, MomentPage(moment: momentById('panic')!));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Breathe out long'), findsOneWidget);
      expect(audio.calls, contains('layer sounds/ocean.m4a'));
      await tester.tap(find.text('Feel unsafe? Talk to someone now'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('talk to someone'), findsWidgets);
      await leave(tester);
    });

    testWidgets('moves through steps on its own, and Next skips', (
      tester,
    ) async {
      await showPushed(tester, MomentPage(moment: momentById('body_tense')!));
      await start(tester, find.text('Begin · 5 min'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Release your neck'), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
      expect(find.text('Open your chest'), findsOneWidget);
      expect(audio.calls.where((c) => c == 'shot sounds/chime.m4a').length, 2);
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Roll your spine'), findsOneWidget);
      await leave(tester);
    });
  });

  group('Breathing', () {
    testWidgets('starts at once with three seconds to get ready', (
      tester,
    ) async {
      await pushRunning(
        tester,
        BreathingPage(practice: practiceById('calm_sigh')!),
      );
      expect(find.text('Get ready… 3'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2800));
      expect(find.text('Breathe in through your nose'), findsOneWidget);
      expect(audio.calls, contains('shot sounds/breath_in_20.m4a'));
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Slowly out through your mouth'), findsOneWidget);
      expect(audio.calls, contains('shot sounds/breath_out_60.m4a'));

      await tester.tap(find.text('Breath sound'));
      await tester.tap(find.text('Easier pace'));
      await tester.tap(find.text('5 min'));
      await tester.pump();
      expect(find.textContaining('breaths a minute'), findsOneWidget);

      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(sessions.added.single.tool, 'calm_sigh');
      expect(sessions.added.single.change, isNull);
      await leave(tester);
    });

    testWidgets('explains why it works', (tester) async {
      await pushRunning(
        tester,
        BreathingPage(practice: practiceById('slow_breathing')!),
      );
      await tester.tap(find.text('Why?'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Steffen'), findsOneWidget);
      await leave(tester);
    });
  });

  group('Move', () {
    testWidgets('sound can start and stop while pages open and close', (
      tester,
    ) async {
      await pushRunning(tester, const _SoundWhileBusy());
      expect(find.text('busy'), findsOneWidget);
      await leave(tester);
      expect(tester.takeException(), isNull);
      expect(audio.calls, contains('layer sounds/rain.m4a'));
      expect(audio.calls.last, 'stop layer');
    });

    testWidgets('a pose shows how, then plays with a countdown', (
      tester,
    ) async {
      await pushRunning(tester, MovePage(practice: practiceById('cat_cow')!));
      expect(find.text('How to do it'), findsOneWidget);
      await tester.tap(find.text('Start · 45 sec'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Cat–cow'), findsWidgets);
      expect(find.text('Last pose. Breathe slowly.'), findsOneWidget);
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Same'));
      await tester.pumpAndSettle();
      expect(sessions.added.single.tool, 'cat_cow');
      await leave(tester);
    });

    testWidgets('a two-sided pose switches sides', (tester) async {
      await pushRunning(
        tester,
        MovePage(practice: practiceById('seated_twist')!),
      );
      await tester.tap(find.text('Start · 1 min'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Right side'), findsOneWidget);
      expect(find.text('Next: switch sides'), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Left side'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('every pose is in the poses list', (tester) async {
      await show(tester, PracticesPage(now: _now));
      await tapVisible(tester, find.text('See all'));
      expect(find.text('15 yoga poses'), findsOneWidget);
    });
  });

  group('Quiet minutes', () {
    testWidgets('sits with the moon and gentle prompts', (tester) async {
      await showPushed(tester, QuietPage(practice: practiceById('quiet')!));
      await start(tester, find.text('Start'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(quietPrompts.first), findsOneWidget);
      expect(audio.calls, contains('shot sounds/chime.m4a'));
      await tester.pump(const Duration(seconds: 41));
      expect(find.text(quietPrompts[1]), findsOneWidget);
      await leave(tester);
    });
  });
}
