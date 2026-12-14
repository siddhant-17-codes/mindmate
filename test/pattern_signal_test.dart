import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/me/me_page.dart';
import 'package:mindmate/features/pattern/pattern_data.dart';
import 'package:mindmate/features/pattern/pattern_page.dart';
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
String _ago(int d) => checkinDay(_now.subtract(Duration(days: d)));

/// Four steady weeks at "Good", then a week at "Heavy".
List<Checkin> _heavyWeek() => [
  for (var d = 34; d >= 7; d--) Checkin(day: _ago(d), mood: 4),
  for (var d = 6; d >= 0; d--) Checkin(day: _ago(d), mood: 1),
];

void main() {
  late FakeSignals signals;
  late FakeScreenings screenings;
  late FakeCircle circle;
  late List<Uri> launched;

  setUp(() {
    signals = FakeSignals();
    screenings = FakeScreenings();
    circle = FakeCircle();
    launched = [];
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
          emailProvider.overrideWithValue('sid@example.com'),
          ...dataOverrides(
            now: _now,
            screenings: screenings,
            signals: signals,
            circle: circle,
            launched: launched,
          ),
        ],
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Early Signal', () {
    testWidgets('a heavy week shows on Today and is saved once', (
      tester,
    ) async {
      await show(tester, TodayPage(now: _now), checkins: _heavyWeek());
      // Two signals are due; Today shows the more serious one.
      expect(find.text('EARLY SIGNAL'), findsOneWidget);
      expect(
        find.textContaining('below your usual on 7 of your last 7'),
        findsOneWidget,
      );
      expect(find.textContaining('much lower than your usual'), findsNothing);
      expect(signals.recorded.toSet(), {
        '${_ago(0)}_drift',
        '${_ago(0)}_drop',
      });
      expect(find.text('See why'), findsOneWidget);
    });

    testWidgets('a dismissed signal stays hidden today', (tester) async {
      signals.stored.add(
        StoredSignal(
          id: '${_ago(0)}_drift',
          day: _ago(0),
          kind: 'drift',
          response: 'dismissed',
        ),
      );
      await show(tester, TodayPage(now: _now), checkins: _heavyWeek());
      expect(find.text('EARLY SIGNAL'), findsOneWidget);
      expect(find.textContaining('much lower than your usual'), findsOneWidget);
    });

    testWidgets('dismiss saves the response', (tester) async {
      await show(tester, TodayPage(now: _now), checkins: _heavyWeek());
      await tester.ensureVisible(find.byTooltip('Dismiss').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Dismiss').first);
      await tester.pump();
      expect(signals.responses.single, endsWith(' dismissed'));
    });

    testWidgets('a shown kind waits a few days before showing again', (
      tester,
    ) async {
      for (final kind in ['drift', 'drop']) {
        signals.stored.add(
          StoredSignal(id: '${_ago(2)}_$kind', day: _ago(2), kind: kind),
        );
      }
      await show(tester, TodayPage(now: _now), checkins: _heavyWeek());
      expect(find.text('EARLY SIGNAL'), findsNothing);
      expect(signals.recorded, isEmpty);
    });

    testWidgets('Check on me from a signal sends and saves the response', (
      tester,
    ) async {
      circle.people.add(
        const CirclePerson(id: 'p1', name: 'Rakesh', phone: '919876543210'),
      );
      await show(tester, TodayPage(now: _now), checkins: _heavyWeek());
      await tester.ensureVisible(find.text('Check on me').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check on me').first);
      await tester.pumpAndSettle();
      expect(find.text('Send on WhatsApp'), findsOneWidget);
      await tester.ensureVisible(find.text('Send on WhatsApp'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send on WhatsApp'));
      await tester.pumpAndSettle();
      expect(launched.single.host, 'wa.me');
      expect(launched.single.path, '/919876543210');
      expect(signals.responses.single, endsWith(' messaged_circle'));
    });
  });

  group('Pattern', () {
    testWidgets('learning your usual, with progress', (tester) async {
      await show(
        tester,
        Scaffold(body: PatternPage(now: _now)),
        checkins: [
          for (var d = 12; d >= 0; d--) Checkin(day: _ago(d), mood: 3),
        ],
      );
      // Days 7-12 ago fall in the four weeks before this one: 6 of 10.
      expect(find.text('6 of 10'), findsOneWidget);
      expect(find.text('Mood calendar'), findsOneWidget);
      expect(find.textContaining('Sleep logged so far: 0 of 14'), findsOneWidget);
    });

    testWidgets('nothing to flag once the usual is known', (tester) async {
      await show(
        tester,
        Scaffold(body: PatternPage(now: _now)),
        checkins: [
          for (var d = 30; d >= 0; d--) Checkin(day: _ago(d), mood: 4),
        ],
      );
      expect(
        find.textContaining('Nothing to flag. Your recent days are close to '
            'your usual (Good).'),
        findsOneWidget,
      );
    });

    testWidgets('the signal explains itself on Pattern', (tester) async {
      await show(
        tester,
        Scaffold(body: PatternPage(now: _now)),
        checkins: _heavyWeek(),
      );
      expect(
        find.textContaining('compares your last 7 days with the 4 weeks before, '
            'when your usual was Good'),
        findsNWidgets(2),
      );
    });

    testWidgets('screenings show the trend and the latest band', (
      tester,
    ) async {
      screenings.items.addAll([
        ScreeningRecord(Instrument.phq9, 4, DateTime(2026, 11, 1)),
        ScreeningRecord(Instrument.phq9, 6, DateTime(2026, 11, 15)),
        ScreeningRecord(Instrument.phq9, 7, DateTime(2026, 12, 1)),
      ]);
      await show(tester, Scaffold(body: PatternPage(now: _now)));
      expect(find.text('Low-mood check'), findsOneWidget);
      expect(find.text('Mild'), findsOneWidget);
      expect(find.text('Last taken 1 Dec'), findsOneWidget);
      expect(
        find.text('1 higher than last time · best to wait until 15 Dec'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('bar-2')), findsOneWidget);
      expect(find.text('Worry check'), findsOneWidget);
      expect(find.text('Not taken yet'), findsOneWidget);
      expect(find.text('Take'), findsOneWidget);
      expect(find.text('Again'), findsOneWidget);
    });
  });

  group('Check on me', () {
    testWidgets('people show on Me and a message can be sent', (tester) async {
      circle.people.add(
        const CirclePerson(
          id: 'p1',
          name: 'Didi',
          phone: '919876543210',
          channel: CircleChannel.sms,
        ),
      );
      await show(tester, const MePage());
      expect(find.text('Check on me'), findsOneWidget);
      await tester.tap(find.text('Didi'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Send by SMS'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send by SMS'));
      await tester.pumpAndSettle();
      expect(launched.single.scheme, 'sms');
      expect(signals.responses, isEmpty);
    });

    testWidgets('adding someone checks the number', (tester) async {
      await show(tester, const MePage());
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Rakesh');
      await tester.enterText(
        find.widgetWithText(TextField, 'Mobile number'),
        '12345',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Use a 10-digit mobile'), findsOneWidget);
      expect(circle.people, isEmpty);

      await tester.enterText(
        find.widgetWithText(TextField, 'Mobile number'),
        '98765 43210',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(circle.people.single.name, 'Rakesh');
      expect(circle.people.single.phone, '919876543210');
    });
  });

  group('Check on me, edit and templates', () {
    const rakesh = CirclePerson(
      id: 'r1',
      name: 'Rakesh',
      phone: '919876543210',
    );

    testWidgets('a saved number can be corrected', (tester) async {
      circle.people.add(rakesh);
      await show(tester, const MePage());
      await tester.tap(find.text('Rakesh'));
      await tester.pumpAndSettle();
      expect(find.text('+91 •••••• 3210'), findsOneWidget);
      expect(find.text('Messages go by WhatsApp'), findsOneWidget);
      // The full number is not shown on the sheet.
      expect(find.textContaining('9876543210'), findsNothing);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Rakesh'), findsOneWidget);
      final phone = find.widgetWithText(TextField, 'Mobile number');
      expect(tester.widget<TextField>(phone).controller!.text, '9876543210');
      await tester.enterText(phone, '98765 00000');
      await tester.tap(find.text('SMS'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      final saved = circle.updated.single;
      expect(saved.phone, '919876500000');
      expect(saved.channel, CircleChannel.sms);
      expect(saved.name, 'Rakesh');
    });

    testWidgets('a template can be chosen, edited and sent', (tester) async {
      circle.people.add(rakesh);
      await show(tester, const MePage());
      await tester.tap(find.text('Rakesh'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a message'), findsOneWidget);
      const second =
          'Hi Rakesh, could you check on me today? Even a short call would '
          'help.';
      await tester.ensureVisible(find.text(second).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(second).first);
      await tester.pumpAndSettle();
      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).controller!.text, second);

      await tester.ensureVisible(find.text('Send on WhatsApp'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send on WhatsApp'));
      await tester.pumpAndSettle();
      expect(
        launched.single.queryParameters['text'],
        second,
      );
      // The chosen words are remembered for next time.
      expect(circle.updated.single.message, second);
    });

    testWidgets('Write my own clears the box and opens the keyboard', (
      tester,
    ) async {
      circle.people.add(rakesh);
      await show(tester, const MePage());
      await tester.tap(find.text('Rakesh'));
      await tester.pumpAndSettle();
      expect(find.textContaining('(you can change it)', findRichText: true), findsOneWidget);
      expect(find.byIcon(FontAwesomeIcons.whatsapp), findsOneWidget);

      await tester.ensureVisible(find.text('Write my own'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Write my own'));
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, isEmpty);
      expect(field.focusNode!.hasFocus, isTrue);

      await tester.enterText(find.byType(TextField), 'Papa, call me?');
      await tester.ensureVisible(find.text('Send on WhatsApp'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send on WhatsApp'));
      await tester.pumpAndSettle();
      expect(launched.single.queryParameters['text'], 'Papa, call me?');
    });

    testWidgets('removing someone from the edit sheet', (tester) async {
      circle.people.add(rakesh);
      await show(tester, const MePage());
      await tester.tap(find.text('Rakesh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Remove Rakesh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove Rakesh'));
      await tester.pumpAndSettle();
      expect(circle.removed, ['r1']);
      expect(find.text('Edit Rakesh'), findsNothing);
    });
  });

  group('Pattern, dates and details', () {
    test('week ranges read naturally', () {
      expect(
        weekRange(DateTime(2026, 11, 16), DateTime(2026, 11, 22)),
        '16–22 Nov',
      );
      expect(
        weekRange(DateTime(2026, 11, 28), DateTime(2026, 12, 4)),
        '28 Nov–4 Dec',
      );
    });

    testWidgets('weeks are dated and a day opens its details', (tester) async {
      await show(
        tester,
        Scaffold(body: PatternPage(now: _now)),
        checkins: [
          Checkin(
            day: _ago(0),
            mood: 4,
            energy: 3,
            sleepHours: 7.5,
            tags: const ['work', 'family'],
            note: 'Long walk',
          ),
        ],
      );
      // 12 Dec 2026 is a Saturday, so the last row is 6–12 Dec.
      expect(find.text('6–12 Dec'), findsOneWidget);
      expect(find.text('Last 30 days'), findsOneWidget);
      expect(find.text('1 of 30'), findsOneWidget);
      expect(find.text('Mood over 4 weeks'), findsOneWidget);

      final day = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label == 'Saturday 12 December, Good',
      );
      await tester.ensureVisible(day);
      await tester.pumpAndSettle();
      await tester.tap(day);
      await tester.pumpAndSettle();
      expect(find.text('Saturday, 12 December'), findsOneWidget);
      expect(find.text('Steady'), findsOneWidget);
      expect(find.text('7–8h'), findsOneWidget);
      expect(find.text('Work, Family'), findsOneWidget);
      expect(find.text('Long walk'), findsOneWidget);
    });
  });
}
