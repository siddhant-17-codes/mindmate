import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/checkin/checkin_store.dart';
import 'package:mindmate/features/today/today_page.dart';
import 'package:mindmate/ui/adaptive.dart';
import 'package:mindmate/ui/mm_card.dart';
import 'package:mindmate_core/mindmate_core.dart';

import 'fakes.dart';

class _Theme implements ThemeModeStore {
  @override
  String? read() => 'night';
  @override
  void write(String v) {}
}

class _Store implements CheckinStore {
  @override
  Stream<List<Checkin>> watchRecent({int days = 90}) => Stream.value(const []);
  @override
  Future<void> save(Checkin checkin, {required bool isNew}) async {}
}

void main() {
  group('frame width', () {
    test('phones use the whole window', () {
      expect(MmLayout.frameWidth(360), 360);
      expect(MmLayout.frameWidth(412), 412);
      expect(MmLayout.frameWidth(720), 720);
    });

    test('a tablet held upright gets a centred column', () {
      expect(MmLayout.frameWidth(800), MmLayout.columnWidth);
      expect(MmLayout.frameWidth(900), MmLayout.columnWidth);
    });

    test('a wide window gets the wide layout, and no more', () {
      expect(MmLayout.frameWidth(1280), MmLayout.wideWidth);
      expect(MmLayout.frameWidth(2560), MmLayout.wideWidth);
    });

    test('taller phones get more room, up to a limit', () {
      expect(MmLayout.room(640), 0);
      expect(MmLayout.room(800), inInclusiveRange(0.3, 0.6));
      expect(MmLayout.room(915), closeTo(0.98, 0.01));
      expect(MmLayout.room(2000), 1);
      expect(MmLayout.scale(915, 76, 92), greaterThan(90));
    });

    test('only wide pages use two columns', () {
      expect(MmLayout.twoColumns(412), isFalse);
      expect(MmLayout.twoColumns(720), isFalse);
      expect(MmLayout.twoColumns(960), isTrue);
    });
  });

  group('MmFrame', () {
    Future<double> widthOf(WidgetTester tester, Size window) async {
      tester.view.physicalSize = window;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: MmTheme.night(),
          home: MmFrame(
            child: Builder(
              builder: (context) =>
                  SizedBox.expand(key: const Key('inside'), child: Text('${MediaQuery.sizeOf(context).width}')),
            ),
          ),
        ),
      );
      return tester.getSize(find.byKey(const Key('inside'))).width;
    }

    testWidgets('leaves a phone alone', (tester) async {
      expect(await widthOf(tester, const Size(412, 915)), 412);
    });

    testWidgets('centres a tablet column and tells the page its width', (
      tester,
    ) async {
      expect(await widthOf(tester, const Size(800, 1280)), 720);
      expect(find.text('720.0'), findsOneWidget);
      final left = tester.getTopLeft(find.byKey(const Key('inside'))).dx;
      expect(left, 40);
    });

    testWidgets('gives a wide window the wide layout', (tester) async {
      expect(await widthOf(tester, const Size(1280, 800)), 960);
    });
  });

  group('Today', () {
    final now = DateTime(2026, 12, 14, 17, 0);

    Future<Rect> lastCard(WidgetTester tester, Size window) async {
      tester.view.physicalSize = window;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            themeModeStoreProvider.overrideWithValue(_Theme()),
            checkinStoreProvider.overrideWithValue(_Store()),
            ...dataOverrides(now: now),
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
          child: MaterialApp(
            theme: MmTheme.night(),
            home: MmFrame(child: TodayPage(now: now)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getRect(
        find.ancestor(
          of: find.text('Mood and worry check'),
          matching: find.byType(MmCard),
        ),
      );
    }

    testWidgets('roomier cards on a taller phone', (tester) async {
      Future<double> askHeight(Size window) async {
        await lastCard(tester, window);
        return tester
            .getSize(
              find.ancestor(
                of: find.text("How's your sky today?"),
                matching: find.byType(MmCard),
              ),
            )
            .height;
      }

      final small = await askHeight(const Size(360, 700));
      final tall = await askHeight(const Size(412, 915));
      expect(tall, greaterThan(small + 20));
    });

    testWidgets('sits in two columns on a wide window', (tester) async {
      final screening = await lastCard(tester, const Size(1280, 800));
      final ask = tester.getRect(find.text("How's your sky today?"));
      final irene = tester.getRect(find.text('Talk to Irene'));
      // Check-in and the mood check share the left column; Irene is on the
      // right, beside them rather than below.
      expect(screening.left, lessThan(ask.right));
      expect(irene.left, greaterThan(ask.right));
    });

    for (final size in const [
      Size(320, 568),
      Size(360, 640),
      Size(360, 800),
      Size(412, 915),
      Size(600, 960),
      Size(800, 1280),
      Size(1280, 800),
    ]) {
      testWidgets('lays out without errors at ${size.width}x${size.height}', (
        tester,
      ) async {
        await lastCard(tester, size);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
