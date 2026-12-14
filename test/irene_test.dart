// Irene against a scripted fake server: no network, no Firebase.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/today/today_page.dart' show firstNameProvider;
import 'package:mindmate/features/irene/about_irene_sheet.dart';
import 'package:mindmate/features/irene/irene_chat.dart';
import 'package:mindmate/features/irene/irene_history_store.dart';
import 'package:mindmate/features/irene/irene_page.dart';
import 'package:mindmate/features/irene/irene_settings.dart';
import 'package:mindmate/services/api/companion_api.dart';
import 'package:mindmate/widgets/help_card.dart';
import 'package:mindmate_core/mindmate_core.dart';

class FakeApi extends CompanionApi {
  FakeApi(this.scripts);

  /// One list of events per call to [chat]; an empty list means the call
  /// throws, as when the phone is offline.
  final List<List<CompanionEvent>> scripts;
  final sent = <List<ChatTurn>>[];
  final summaries = <String?>[];
  final pages = <Map<String, String>?>[];
  final returning = <int?>[];
  final shown = <List<String>>[];
  final steps = <Map<String, Object?>?>[];

  @override
  Stream<CompanionEvent> chat(
    List<ChatTurn> turns, {
    String? summary,
    Map<String, String>? page,
    int? returningHours,
    List<String> shown = const [],
    Map<String, Object?>? step,
    DateTime? localTime,
  }) {
    sent.add(List.of(turns));
    steps.add(step);
    this.shown.add(List.of(shown));
    summaries.add(summary);
    pages.add(page);
    returning.add(returningHours);
    final script = scripts.isEmpty ? <CompanionEvent>[] : scripts.removeAt(0);
    if (script.isEmpty) return Stream.error(const SocketException('offline'));
    return Stream.fromIterable(script);
  }

  @override
  void close() {}
}

SteadyBank loadBank() => SteadyBank.fromJson(
  jsonDecode(File('shared/irene/responses.json').readAsStringSync())
      as Map<String, dynamic>,
);

SafetyRules loadRules() => SafetyRules.fromJson(
  jsonDecode(File('shared/safety/phrases.json').readAsStringSync())
      as Map<String, dynamic>,
);

class _Settings implements IreneSettingsStore {
  bool? value;
  @override
  bool? readSeesPattern() => value;
  @override
  void writeSeesPattern(bool v) => value = v;
}

class _Theme implements ThemeModeStore {
  @override
  String? read() => 'night';
  @override
  void write(String v) {}
}

class _Checkins implements CheckinStore {
  _Checkins(this.items);
  final List<Checkin> items;
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value(items);
  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {}
}

/// Fixed at 8:30 pm so greetings and starters do not depend on the hour
/// the tests run.
DateTime fixedNow = DateTime(2026, 12, 13, 20, 30);

IreneChat chatWith(
  FakeApi api, {
  IreneTopic? topic,
  String? summary,
  SteadyBank? bank,
  IreneHistory? history,
}) {
  final h = history ?? IreneHistory(MemoryIreneHistoryStore(), clock: () => fixedNow);
  return IreneChat(
    api: api,
    rules: Future.value(loadRules()),
    bank: Future.value(bank ?? loadBank()),
    history: h,
    conversation: h.open(topicTitle: topic?.title, topicText: topic?.text),
    summary: () => summary,
  );
}

const ok = [
  RiskEvent(RiskLevel.none, null),
  ModelEvent('gemini-3.5-flash-lite'),
  DeltaEvent('I hear '),
  DeltaEvent('you.'),
  DoneEvent(RiskLevel.none),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(resetIreneHistories);

  group('a reply always comes', () {
    test('streams deltas into one reply', () async {
      final c = chatWith(FakeApi([ok]));
      await c.send('  rough day  ');
      expect(c.messages, hasLength(2));
      expect(c.messages[0].text, 'rough day');
      expect(c.messages[1].text, 'I hear you.');
      expect(c.messages[1].done, isTrue);
      expect(c.busy, isFalse);
      expect(c.crisis, isFalse);
    });

    test('offline: the phone answers from the written-ahead replies', () async {
      final api = FakeApi([[]]);
      final c = chatWith(api);
      await c.send('I failed my exam');
      expect(c.messages[1].model, 'steady-phone');
      expect(
        loadBank().situations
            .firstWhere((s) => s.id == 'exam_failed')
            .replies[SteadyLang.en],
        contains(c.messages[1].text),
      );
    });

    test('a failure event is never shown; steady mode answers', () async {
      final c = chatWith(
        FakeApi([
          [const FailureEvent('model_unavailable', 'Busy.')],
        ]),
      );
      await c.send('I cannot sleep at night');
      expect(c.messages[1].text, isNot(contains('Busy')));
      expect(c.messages[1].model, 'steady-phone');
      expect(c.lastTiming, startsWith('MM_TIMING'));
    });

    test('a reply that breaks off is replaced by a whole one', () async {
      final c = chatWith(
        FakeApi([
          [
            const RiskEvent(RiskLevel.none, null),
            const DeltaEvent('I hear th'),
            const FailureEvent('stream_failed', 'Dropped.'),
          ],
        ]),
      );
      await c.send('bad day');
      expect(c.messages[1].text, isNot('I hear th'));
      expect(c.messages[1].model, 'steady-phone');
    });

    test('even without the bundled replies there is an answer', () async {
      final h = IreneHistory(MemoryIreneHistoryStore());
      final c = IreneChat(
        api: FakeApi([[]]),
        rules: Future.value(null),
        bank: Future.value(null),
        history: h,
        conversation: h.open(),
      );
      await c.send('hello');
      expect(c.messages[1].text, IreneChat.lastResort);
    });

    test('a retract replaces the reply text', () async {
      final c = chatWith(
        FakeApi([
          [
            const DeltaEvent('Something unsafe.'),
            const RetractEvent('Safer words.'),
            const DoneEvent(RiskLevel.none),
          ],
        ]),
      );
      await c.send('hi');
      expect(c.messages[1].text, 'Safer words.');
    });

    test('the timing line never contains message text', () async {
      final c = chatWith(
        FakeApi([
          [
            const DeltaEvent('Private reply text.'),
            const TimingEvent(steps: {'guard_in': 430}, totalMs: 900),
            const DoneEvent(RiskLevel.none),
          ],
        ]),
      );
      await c.send('a private worry');
      expect(c.lastTiming, contains('server_total=900ms'));
      expect(c.lastTiming, isNot(contains('rivate')));
    });
  });

  group('safety', () {
    test('offline crisis: helpline at once, and the fixed reply', () async {
      final c = chatWith(FakeApi([[]]));
      await c.send('I want to end my life');
      expect(c.crisis, isTrue);
      expect(c.help?.phone, '14416');
      expect(c.messages[1].text, loadBank().crisisReply);
    });

    test('a crisis risk event from the server pins the helpline', () async {
      final c = chatWith(
        FakeApi([
          [
            const RiskEvent(RiskLevel.crisis, HelpLine.teleManas),
            const DeltaEvent('Please call.'),
            const DoneEvent(RiskLevel.crisis),
          ],
        ]),
      );
      await c.send('everything is too much');
      expect(c.crisis, isTrue);
    });
  });

  group('what Irene is given', () {
    test('the check-in summary goes only when provided', () async {
      final api = FakeApi([ok, ok]);
      await chatWith(api, summary: 'Mood mostly low.').send('hi');
      await chatWith(api).send('hi');
      expect(api.summaries, ['Mood mostly low.', null]);
    });

    test('a page goes with every message of its conversation', () async {
      final api = FakeApi([ok, ok]);
      final c = chatWith(
        api,
        topic: const IreneTopic(title: 'Letter', text: 'Dear Papa'),
      );
      await c.send('one');
      await c.send('two');
      expect(api.pages, [
        {'title': 'Letter', 'text': 'Dear Papa'},
        {'title': 'Letter', 'text': 'Dear Papa'},
      ]);
      expect(api.sent.last.map((t) => t.text), ['one', 'I hear you.', 'two']);
    });

    test('offline with a page: steady mode reads the page', () async {
      final c = chatWith(
        FakeApi([[]]),
        topic: const IreneTopic(title: '', text: 'I failed my exam again'),
      );
      await c.send('can we talk about this');
      expect(
        loadBank().situations
            .firstWhere((s) => s.id == 'exam_failed')
            .replies[SteadyLang.en],
        contains(c.messages[1].text),
      );
    });

    test('empty, busy and over-long messages are not sent', () async {
      final api = FakeApi([]);
      final c = chatWith(api);
      expect(await c.send('   '), SendRefusal.empty);
      expect(await c.send('x' * 2001), SendRefusal.tooLong);
      expect(api.sent, isEmpty);
    });
  });

  group('history', () {
    test('messages are kept and a reopened chat carries on', () async {
      final store = MemoryIreneHistoryStore();
      final h = IreneHistory(store, clock: () => fixedNow);
      final api = FakeApi([ok, ok]);
      await chatWith(api, history: h).send('first');
      await h.settled();

      final again = IreneHistory(store, clock: () => fixedNow);
      await again.load();
      final c = chatWith(api, history: again);
      expect(c.messages.map((m) => m.text), ['first', 'I hear you.']);
      await c.send('second');
      expect(api.sent.last.map((t) => t.text), [
        'first',
        'I hear you.',
        'second',
      ]);
      expect(store.mirrored, hasLength(4));
    });

    test('a return after hours is told to Irene; old turns are not sent', () async {
      var now = fixedNow;
      final h = IreneHistory(MemoryIreneHistoryStore(), clock: () => now);
      final api = FakeApi([ok, ok]);
      await chatWith(api, history: h).send('yesterday morning');
      now = now.add(const Duration(hours: 40));
      await chatWith(api, history: h).send('back again');
      expect(api.returning, [null, 40]);
      expect(api.sent.last.map((t) => t.text), ['back again']);
    });

    test('Irene is told which step was done and how it went, once', () async {
      const offer = [
        RiskEvent(RiskLevel.none, null),
        ModelEvent('gemini-3.5-flash-lite'),
        DeltaEvent('A slow wind-down might help.'),
        SuggestEvent('cant_sleep'),
        DoneEvent(RiskLevel.none),
      ];
      final h = IreneHistory(MemoryIreneHistoryStore(), clock: () => fixedNow);
      final api = FakeApi([ok, offer, ok, ok]);
      final c = chatWith(api, history: h);
      await c.send('hi');
      await c.send('I cannot sleep');
      expect(c.messages.last.suggestion, 'cant_sleep');
      c.stepBack(c.messages.last, finished: true, feel: MoodChange.better);
      await c.send('I feel a little calmer');
      expect(api.steps.last, {'id': 'cant_sleep', 'outcome': 'better'});
      await c.send('thanks');
      expect(api.steps.last, isNull);
    });

    test('leaving a step early is told as such', () async {
      const offer = [
        RiskEvent(RiskLevel.none, null),
        ModelEvent('gemini-3.5-flash-lite'),
        DeltaEvent('A slow wind-down might help.'),
        SuggestEvent('cant_sleep'),
        DoneEvent(RiskLevel.none),
      ];
      final h = IreneHistory(MemoryIreneHistoryStore(), clock: () => fixedNow);
      final api = FakeApi([ok, offer, ok]);
      final c = chatWith(api, history: h);
      await c.send('hi');
      await c.send('I cannot sleep');
      c.stepBack(c.messages.last, finished: false);
      await c.send("couldn't finish");
      expect(api.steps.last, {'id': 'cant_sleep', 'outcome': 'left'});
    });

    test('a crisis in the last day keeps the helpline when reopened', () async {
      final h = IreneHistory(MemoryIreneHistoryStore(), clock: () => fixedNow);
      await chatWith(FakeApi([[]]), history: h).send('I want to end my life');
      expect(chatWith(FakeApi([]), history: h).crisis, isTrue);
    });
  });

  group('screens', () {
    late MemoryIreneHistoryStore store;
    setUp(() => store = MemoryIreneHistoryStore());

    Future<_Settings> pump(
      WidgetTester tester, {
      List<List<CompanionEvent>> scripts = const [],
      IreneTopic? topic,
      List<Checkin> checkins = const [],
      Widget? child,
      FakeApi? api,
    }) async {
      final settings = _Settings();
      api ??= FakeApi([...scripts]);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            companionApiProvider.overrideWithValue(() => api!),
            ireneUidProvider.overrideWith((_) => Stream.value('tester')),
            ireneHistoryStoreProvider.overrideWithValue((_) => store),
            ireneClockProvider.overrideWithValue(() => fixedNow),
            firstNameProvider.overrideWith((_) => Stream.value('Siddhant')),
            safetyRulesProvider.overrideWith((_) async => loadRules()),
            steadyBankProvider.overrideWith((_) async => loadBank()),
            ireneSettingsStoreProvider.overrideWithValue(settings),
            themeModeStoreProvider.overrideWithValue(_Theme()),
            checkinStoreProvider.overrideWithValue(_Checkins(checkins)),
          ],
          child: MaterialApp(home: child ?? IrenePage(topic: topic)),
        ),
      );
      await tester.pumpAndSettle();
      return settings;
    }

    testWidgets('an empty chat introduces Irene and offers ways to begin', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(const Key('irene-intro')), findsOneWidget);
      expect(find.text('Evening, Siddhant.'), findsOneWidget);
      expect(find.text("What's on your mind this evening?"), findsOneWidget);
      expect(find.text('AI companion, not a person'), findsOneWidget);
      expect(find.text('I had a rough day'), findsOneWidget);
    });

    testWidgets('a starter sends a message and the reply appears', (
      tester,
    ) async {
      await pump(tester, scripts: [ok]);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      expect(find.text('I had a rough day'), findsOneWidget);
      expect(find.text('I hear you.'), findsOneWidget);
      expect(find.byKey(const Key('irene-intro')), findsNothing);
    });

    testWidgets('offline, a typed message still gets an answer', (
      tester,
    ) async {
      await pump(tester, scripts: [[]]);
      await tester.enterText(
        find.byKey(const Key('irene-input')),
        'I feel so lonely',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('irene-send')));
      await tester.pumpAndSettle();
      final lonely =
          loadBank().situations
              .firstWhere((s) => s.id == 'lonely')
              .replies[SteadyLang.en]!;
      expect(
        lonely.any((r) => find.text(r).evaluate().isNotEmpty),
        isTrue,
      );
    });

    testWidgets('a crisis message shows the helpline card', (tester) async {
      await pump(tester, scripts: [[]]);
      await tester.enterText(
        find.byKey(const Key('irene-input')),
        'I want to end my life',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('irene-send')));
      await tester.pumpAndSettle();
      expect(find.byType(HelpCard), findsOneWidget);
    });

    testWidgets('About Irene: plain points, and the check-in switch', (
      tester,
    ) async {
      final today = DateTime.now();
      final settings = await pump(
        tester,
        checkins: [
          Checkin(day: checkinDay(today), mood: 2, sleepHours: 5),
          Checkin(
            day: checkinDay(today.subtract(const Duration(days: 1))),
            mood: 2,
            sleepHours: 5,
          ),
        ],
      );
      await tester.tap(find.byKey(const Key('irene-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-about')));
      await tester.pumpAndSettle();
      expect(find.text('An AI, not a person'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      expect(find.textContaining('team'), findsNothing);
      expect(find.textContaining('2 check-ins in the last 7 days'), findsOneWidget);
      await tester.tap(find.byKey(const Key('irene-sees-pattern')));
      await tester.pumpAndSettle();
      expect(settings.value, isTrue);
      expect(find.text('On'), findsOneWidget);
      expect(find.textContaining('Irene gets exactly this'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('irene-about-close')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-about-close')));
      await tester.pumpAndSettle();
      expect(find.byType(AboutIreneSheet), findsNothing);
    });

    testWidgets('the switch can be dragged as well as tapped', (tester) async {
      final settings = await pump(tester);
      await tester.tap(find.byKey(const Key('irene-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-about')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('irene-sees-pattern')),
        const Offset(40, 0),
      );
      await tester.pumpAndSettle();
      expect(settings.value, isTrue);
      await tester.drag(
        find.byKey(const Key('irene-sees-pattern')),
        const Offset(-40, 0),
      );
      await tester.pumpAndSettle();
      expect(settings.value, isFalse);
    });

    testWidgets('tapping a message shows its date and time', (tester) async {
      await pump(tester, scripts: [ok]);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      expect(find.text('13 Dec, 8:30 pm'), findsNothing);
      await tester.tap(find.text('I had a rough day'));
      await tester.pumpAndSettle();
      expect(find.text('13 Dec, 8:30 pm'), findsOneWidget);
    });

    testWidgets('a long press offers to delete one message', (tester) async {
      await pump(tester, scripts: [ok]);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('I had a rough day'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('msg-copy')), findsOneWidget);
      expect(find.byKey(const Key('msg-edit')), findsOneWidget);
      await tester.tap(find.byKey(const Key('msg-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-confirm-delete')));
      await tester.pumpAndSettle();
      expect(find.text('I had a rough day'), findsNothing);
      expect(find.text('You deleted this message'), findsOneWidget);
      expect(find.text('I hear you.'), findsOneWidget);
      // The marker keeps its place: before Irene's reply, not after it.
      expect(
        tester.getTopLeft(find.byKey(const Key('irene-deleted'))).dy,
        lessThan(tester.getTopLeft(find.text('I hear you.')).dy),
      );
    });

    testWidgets('editing a message replaces it and what followed', (
      tester,
    ) async {
      const second = [
        RiskEvent(RiskLevel.none, null),
        ModelEvent('gemini-3.5-flash-lite'),
        DeltaEvent('Thank you for telling me.'),
        DoneEvent(RiskLevel.none),
      ];
      await pump(tester, scripts: [ok, second]);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('I had a rough day'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('msg-edit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('irene-editing')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('irene-input')),
        'I had a hard day',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('irene-send')));
      await tester.pumpAndSettle();
      expect(find.text('I had a rough day'), findsNothing);
      expect(find.text('I hear you.'), findsNothing);
      expect(find.text('I had a hard day'), findsOneWidget);
      expect(find.text('Thank you for telling me.'), findsOneWidget);
      expect(find.byKey(const Key('irene-editing')), findsNothing);
    });

    testWidgets('a quote from someone else is set apart and credited', (
      tester,
    ) async {
      const verse = [
        RiskEvent(RiskLevel.none, null),
        ModelEvent('gemini-3.5-flash-lite'),
        DeltaEvent('Here is one.\n\n> The wound is the place\n'),
        DeltaEvent('> where the light enters you.\n> \u2014 Rumi'),
        DoneEvent(RiskLevel.none),
      ];
      await pump(tester, scripts: [verse]);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      expect(find.textContaining('where the light enters you.'), findsOneWidget);
      expect(find.text('\u2014 Rumi'), findsOneWidget);
      expect(find.textContaining('> '), findsNothing);
    });

    testWidgets('a suggested step shows as a card, and is remembered', (
      tester,
    ) async {
      const step = [
        RiskEvent(RiskLevel.none, null),
        ModelEvent('gemini-3.5-flash-lite'),
        DeltaEvent('A slow wind-down might help.'),
        SuggestEvent('cant_sleep'),
        DoneEvent(RiskLevel.none),
      ];
      const unknown = [
        RiskEvent(RiskLevel.none, null),
        ModelEvent('gemini-3.5-flash-lite'),
        DeltaEvent('Okay.'),
        SuggestEvent('not_in_this_app'),
        DoneEvent(RiskLevel.none),
      ];
      final api = FakeApi([ok, step, unknown]);
      await pump(tester, api: api);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('irene-step')), findsNothing);
      await tester.enterText(find.byKey(const Key('irene-input')), 'I cannot sleep');
      await tester.pump();
      await tester.tap(find.byKey(const Key('irene-send')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('irene-step')), findsOneWidget);
      expect(find.text("Can't sleep"), findsOneWidget);
      await tester.enterText(find.byKey(const Key('irene-input')), 'thanks');
      await tester.pump();
      await tester.tap(find.byKey(const Key('irene-send')));
      await tester.pumpAndSettle();
      // The app tells the server what was already offered, and ignores an
      // id it cannot open.
      expect(api.shown.last, ['cant_sleep']);
      expect(find.byKey(const Key('irene-step')), findsOneWidget);
    });

    testWidgets('back from a step, the person can tap what to say', (
      tester,
    ) async {
      final seed = IreneArchive();
      final chat = seed.open(now: fixedNow, newId: () => 'c1');
      seed.record(
        chat,
        IreneEntry(id: 'u', role: 'user', text: 'I cannot sleep', at: fixedNow),
      );
      seed.record(
        chat,
        IreneEntry(
          id: 'a',
          role: 'assistant',
          text: 'A slow wind-down might help.',
          at: fixedNow,
          suggest: 'cant_sleep',
          outcome: 'same',
        ),
      );
      store = MemoryIreneHistoryStore(seed);
      final api = FakeApi([ok]);
      await pump(tester, api: api);
      expect(find.byKey(const Key('irene-followups')), findsOneWidget);
      expect(find.text('Not much changed'), findsOneWidget);
      expect(find.text('Again'), findsOneWidget);
      await tester.tap(find.byKey(const Key('irene-followup-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('irene-followups')), findsNothing);
      expect(api.steps.last, {'id': 'cant_sleep', 'outcome': 'same'});
      expect(api.sent.last.last.text, 'Something else is bothering me');
    });

    testWidgets('a chat about a page names the page', (tester) async {
      await pump(
        tester,
        topic: const IreneTopic(title: 'Unsent letter', text: 'Dear Papa'),
      );
      expect(find.byKey(const Key('irene-topic')), findsOneWidget);
      expect(find.textContaining('Unsent letter'), findsOneWidget);
      expect(find.text('What would you like to say about it?'), findsOneWidget);
    });

    testWidgets('the chat is there when Irene is opened again', (tester) async {
      await pump(tester, scripts: [ok]);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await pump(tester);
      expect(find.text('I had a rough day'), findsOneWidget);
      expect(find.text('I hear you.'), findsOneWidget);
      expect(find.text('Today · 13 Dec'), findsOneWidget);
      expect(find.byKey(const Key('irene-intro')), findsNothing);
    });

    testWidgets('start fresh, then find the earlier chat in Past chats', (
      tester,
    ) async {
      await pump(tester, scripts: [ok]);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-start-fresh')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('irene-intro')), findsOneWidget);

      await tester.tap(find.byKey(const Key('irene-past')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('irene-past-0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('irene-past-0')));
      await tester.pumpAndSettle();
      expect(find.text('I hear you.'), findsOneWidget);
    });

    testWidgets('a past chat can be deleted', (tester) async {
      await pump(tester, scripts: [ok]);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-start-fresh')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-past')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete this chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-confirm-delete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('irene-past-empty')), findsOneWidget);
      expect(store.forgotten, hasLength(1));
    });

    testWidgets('delete all chats from About Irene', (tester) async {
      await pump(tester, scripts: [ok]);
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-about')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('irene-delete-all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-delete-all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('irene-confirm-delete')));
      await tester.pumpAndSettle();
      expect(store.forgotten, hasLength(1));
    });

    testWidgets('markdown marks in a reply are not shown', (tester) async {
      await pump(
        tester,
        scripts: [
          [
            const DeltaEvent('Here is one: **"You are enough."**\n- *breathe*'),
            const DoneEvent(RiskLevel.none),
          ],
        ],
      );
      await tester.tap(find.byKey(const Key('irene-starter-0')));
      await tester.pumpAndSettle();
      expect(find.textContaining('**'), findsNothing);
      expect(find.textContaining('*breathe*'), findsNothing);
      expect(find.text('Here is one: "You are enough."'), findsOneWidget);
      expect(find.text('•'), findsOneWidget);
    });
  });
}
