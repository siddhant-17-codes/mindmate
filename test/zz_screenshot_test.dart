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
import 'package:mindmate/features/irene/irene_page.dart';
import 'package:mindmate/features/irene/irene_settings.dart';
import 'package:mindmate/services/api/companion_api.dart';
import 'package:mindmate_core/mindmate_core.dart';

class _Theme implements ThemeModeStore {
  _Theme(this.value);
  String? value;
  @override
  String? read() => value;
  @override
  void write(String v) => value = v;
}

class _Settings implements IreneSettingsStore {
  bool? value = true;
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

List<CompanionEvent> _say(String text) => [
  const RiskEvent(RiskLevel.none, null),
  const ModelEvent('gemini'),
  DeltaEvent(text),
  const DoneEvent(RiskLevel.none),
];

void main() {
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
  }) async {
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
          chatSaverProvider.overrideWithValue(() => const NoChatSaver()),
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

  Future<void> talk(WidgetTester t) async {
    await t.tap(find.byKey(const Key('irene-starter-0')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const Key('irene-input')),
      'mujhe raat ko neend nahi aati, exams ki tension hai',
    );
    await t.tap(find.byKey(const Key('irene-send')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('irene-input')), 'Thoda aur batau?');
  }

  final convo = [
    _say(
      "I'm sorry today was rough. That sounds like a lot to carry. What was "
      'the hardest moment of it?',
    ),
    <CompanionEvent>[],
  ];

  testWidgets('empty night', (t) => shoot(t, 'empty_night'));
  testWidgets('empty day', (t) => shoot(t, 'empty_day', theme: 'day'));
  testWidgets(
    'talk night',
    (t) => shoot(t, 'talk_night', scripts: convo, before: () => talk(t)),
  );
  testWidgets(
    'talk day',
    (t) => shoot(
      t,
      'talk_day',
      theme: 'day',
      scripts: convo,
      before: () => talk(t),
    ),
  );
  testWidgets(
    'about night',
    (t) => shoot(
      t,
      'about_night',
      before: () => t.tap(find.byKey(const Key('irene-about'))),
    ),
  );
  testWidgets(
    'about day',
    (t) => shoot(
      t,
      'about_day',
      theme: 'day',
      before: () => t.tap(find.byKey(const Key('irene-about'))),
    ),
  );
  testWidgets(
    'topic night',
    (t) => shoot(
      t,
      'topic_night',
      topic: const IreneTopic(
        title: 'Unsent letter to Papa',
        text: 'Dear Papa, I wish you listened when I said I am tired.',
      ),
    ),
  );
  testWidgets(
    'crisis night',
    (t) => shoot(
      t,
      'crisis_night',
      scripts: [<CompanionEvent>[]],
      before: () async {
        await t.enterText(
          find.byKey(const Key('irene-input')),
          'I want to end my life',
        );
        await t.tap(find.byKey(const Key('irene-send')));
      },
    ),
  );
}
