// Temporary: renders Irene's screens at the Redmi 10A's size with the real
// fonts and prints them as base64 PNG for checking from the CI log.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/irene/irene_chat.dart';
import 'package:mindmate/features/me/me_page.dart';
import 'package:mindmate/features/irene/irene_history_store.dart';
import 'package:mindmate/features/today/today_page.dart' show firstNameProvider;
import 'package:mindmate/features/irene/irene_page.dart';
import 'package:mindmate/features/irene/irene_settings.dart';
import 'package:mindmate/services/api/companion_api.dart';
import 'package:mindmate_core/mindmate_core.dart';

import 'fakes.dart';

class _Theme implements ThemeModeStore {
  _Theme(this.value);
  String? value;
  @override
  String? read() => value;
  @override
  void write(String v) => value = v;
}

class _Settings implements IreneSettingsStore {
  bool? value = false;
  @override
  bool? readSeesPattern() => value;
  @override
  void writeSeesPattern(bool v) => value = v;
}

class _Checkins implements CheckinStore {
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) {
    final t = DateTime.now();
    String d(int b) => checkinDay(t.subtract(Duration(days: b)));
    return Stream.value([
      Checkin(day: d(0), mood: 2, sleepHours: 5, tags: const ['exams']),
      Checkin(day: d(1), mood: 2, sleepHours: 5.5, tags: const ['exams']),
      Checkin(day: d(2), mood: 3, sleepHours: 6),
      Checkin(day: d(8), mood: 4),
      Checkin(day: d(9), mood: 4),
    ]);
  }

  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {}
}

class _Api extends CompanionApi {
  _Api(this.scripts);
  final List<List<CompanionEvent>> scripts;
  @override
  Stream<CompanionEvent> chat(
    List<ChatTurn> turns, {
    String? summary,
    Map<String, String>? page,
    int? returningHours,
  }) {
    final s = scripts.isEmpty ? <CompanionEvent>[] : scripts.removeAt(0);
    if (s.isEmpty) return Stream.error(const SocketException('offline'));
    return Stream.fromIterable(s);
  }

  @override
  void close() {}
}

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final file = File(f);
    if (!file.existsSync()) return;
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}

SteadyBank _bank() => SteadyBank.fromJson(
  jsonDecode(File('shared/irene/responses.json').readAsStringSync())
      as Map<String, dynamic>,
);

SafetyRules _rules() => SafetyRules.fromJson(
  jsonDecode(File('shared/safety/phrases.json').readAsStringSync())
      as Map<String, dynamic>,
);


final now = DateTime(2026, 12, 13, 20, 31);

IreneEntry _e(String role, String text, DateTime at) =>
    IreneEntry(id: IreneHistory.newId(), role: role, text: text, at: at);

IreneArchive _archive() {
  final y = DateTime(2026, 12, 12, 22, 10);
  final t = DateTime(2026, 12, 13, 20, 24);
  final ongoing = IreneConversation(id: 'ongoing', startedAt: y);
  final page = IreneConversation(
    id: 'page',
    startedAt: DateTime(2026, 12, 10, 18),
    topicTitle: 'Unsent letter to Papa',
    topicText: 'Dear Papa',
  );
  final older = IreneConversation(id: 'older', startedAt: DateTime(2026, 12, 2, 9));
  final a = IreneArchive();
  for (final e in [
    _e('user', 'Exams kal se hai, bahut tension ho rahi hai', y),
    _e(
      'assistant',
      'Exams se pehle tension hona bilkul normal hai. Aaj raat ke liye ek '
          'chhota sa kaam: kal ka pehla topic likh lo, phir phone side mein '
          'rakh do. Kaisa lagega?',
      y.add(const Duration(minutes: 1)),
    ),
    _e('user', 'I had a rough day', t),
    _e(
      'assistant',
      "I'm sorry today was rough. Here is a thought some people find "
          'steadying:\n\n> **"You don\'t have to see the whole staircase, '
          'just take the first step."** — Martin Luther King Jr.\n\n'
          'If it helps, try one of these:\n- *Breathe* in for 4, out for 6\n'
          '- Write one line about what felt heaviest',
      t.add(const Duration(minutes: 1)),
    ),
    _e('user', 'Koi shayari bhi sunao', t.add(const Duration(minutes: 3))),
    _e(
      'assistant',
      'Zaroor. Ye Ghalib ki hai:\n\n> हज़ारों ख्वाहिशें ऐसी कि हर ख्वाहिश पे दम निकले\n'
          '> बहुत निकले मेरे अरमान, लेकिन फिर भी कम निकले\n> — Mirza Ghalib\n\n'
          'Ye line bhi yaad dilata hai ki adhoora hona insaan hone ka hissa hai.',
      t.add(const Duration(minutes: 4)),
    ),
  ]) {
    a.record(ongoing, e);
  }
  a.record(page, _e('user', 'Can we talk about this letter?', DateTime(2026, 12, 10, 18)));
  a.record(older, _e('user', 'I keep comparing myself to my friends', DateTime(2026, 12, 2, 9)));
  a.record(ongoing, a.byId('ongoing')!.entries.removeLast());
  return a;
}

void main() {
  setUp(resetIreneHistories);
  setUpAll(() async {
    await _font('PlusJakartaSans', [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'])
        'fonts/PlusJakartaSans-$w.ttf',
    ]);
    await _font('Fraunces', ['fonts/Fraunces-Regular.ttf']);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      await _font('MaterialIcons', [
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
    }
  });

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    String theme = 'night',
    IreneTopic? topic,
    List<List<CompanionEvent>> scripts = const [],
    Future<void> Function()? before,
    bool withHistory = false,
  }) async {
    final store = MemoryIreneHistoryStore(withHistory ? _archive() : null);
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    final api = _Api([...scripts]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme(theme)),
          checkinStoreProvider.overrideWithValue(_Checkins()),
          companionApiProvider.overrideWithValue(() => api),
          ireneUidProvider.overrideWith((_) => Stream.value('shot')),
          ireneHistoryStoreProvider.overrideWithValue((_) => store),
          ireneClockProvider.overrideWithValue(() => now),
          firstNameProvider.overrideWith((_) => Stream.value('Siddhant')),
          safetyRulesProvider.overrideWith((_) async => _rules()),
          steadyBankProvider.overrideWith((_) async => _bank()),
          ireneSettingsStoreProvider.overrideWithValue(_Settings()),
        ],
        child: RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'PlusJakartaSans'),
            home: IrenePage(topic: topic),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (before != null) {
      await before();
      await tester.pumpAndSettle();
    }
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    final b64 = base64Encode(bytes!);
    // ignore: avoid_print
    print('SHOT-BEGIN $name');
    for (var i = 0; i < b64.length; i += 900) {
      final end = i + 900 > b64.length ? b64.length : i + 900;
      // ignore: avoid_print
      print('SHOT $name ${b64.substring(i, end)}');
    }
    // ignore: avoid_print
    print('SHOT-END $name');
  }

  Future<void> menu(WidgetTester t, String key) async {
    await t.tap(find.byKey(const Key('irene-menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key(key)));
  }

  Future<void> me(WidgetTester tester, String name, String theme) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Theme(theme)),
          checkinStoreProvider.overrideWithValue(_Checkins()),
          firstNameProvider.overrideWith((ref) => Stream.value('Siddhant')),
          emailProvider.overrideWithValue('sid@example.com'),
          ...dataOverrides(now: DateTime(2026, 12, 13, 20, 31)),
          meActionsProvider.overrideWithValue(
            MeActions(
              exportData: () async {},
              deleteAccount: () async {},
              signOut: () async {},
            ),
          ),
        ],
        child: RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'PlusJakartaSans'),
            home: const MePage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    final b64 = base64Encode(bytes!);
    // ignore: avoid_print
    print('SHOT-BEGIN $name');
    for (var i = 0; i < b64.length; i += 900) {
      final end = i + 900 > b64.length ? b64.length : i + 900;
      // ignore: avoid_print
      print('SHOT $name ${b64.substring(i, end)}');
    }
    // ignore: avoid_print
    print('SHOT-END $name');
  }

  testWidgets('me night', (t) => me(t, 'me_night', 'night'));
  testWidgets('me day', (t) => me(t, 'me_day', 'day'));
  testWidgets(
    'actions night',
    (t) => shoot(t, 'actions_night', withHistory: true, before: () async {
      await t.longPress(find.text('Koi shayari bhi sunao'));
    }),
  );
  testWidgets(
    'editing day',
    (t) => shoot(t, 'editing_day', theme: 'day', withHistory: true, before: () async {
      await t.longPress(find.text('Koi shayari bhi sunao'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('msg-edit')));
    }),
  );
  testWidgets(
    'about night on',
    (t) => shoot(
      t,
      'about_night_on',
      before: () async {
        await menu(t, 'irene-about');
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('irene-sees-pattern')));
      },
    ),
  );
  testWidgets(
    'tapped time day',
    (t) => shoot(t, 'tapped_day', theme: 'day', withHistory: true, before: () async {
      await t.tap(find.text('Koi shayari bhi sunao'));
    }),
  );
  testWidgets('empty night', (t) => shoot(t, 'empty_night'));
  testWidgets('empty day', (t) => shoot(t, 'empty_day', theme: 'day'));
  testWidgets('talk night', (t) => shoot(t, 'talk_night', withHistory: true));
  testWidgets(
    'talk day',
    (t) => shoot(t, 'talk_day', theme: 'day', withHistory: true),
  );
  testWidgets(
    'typing day',
    (t) => shoot(
      t,
      'typing_day',
      theme: 'day',
      before: () async {
        await t.enterText(find.byKey(const Key('irene-input')), 'Thoda aur batau?');
      },
    ),
  );
  testWidgets(
    'about night',
    (t) => shoot(t, 'about_night', before: () => menu(t, 'irene-about')),
  );
  testWidgets(
    'about day',
    (t) => shoot(
      t,
      'about_day',
      theme: 'day',
      before: () => menu(t, 'irene-about'),
    ),
  );
  testWidgets(
    'about day on',
    (t) => shoot(
      t,
      'about_day_on',
      theme: 'day',
      before: () async {
        await menu(t, 'irene-about');
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('irene-sees-pattern')));
      },
    ),
  );
  testWidgets(
    'menu night',
    (t) => shoot(t, 'menu_night', withHistory: true, before: () async {
      await t.tap(find.byKey(const Key('irene-menu')));
    }),
  );
  testWidgets(
    'past day',
    (t) => shoot(t, 'past_day', theme: 'day', withHistory: true, before: () async {
      await t.tap(find.byKey(const Key('irene-past')));
    }),
  );
  testWidgets(
    'topic night',
    (t) => shoot(
      t,
      'topic_night',
      topic: const IreneTopic(
        title: 'A letter I will not send',
        text: 'Dear Didi, I miss how we used to talk.',
      ),
    ),
  );
}
