import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/screens/balance/yoga_page.dart';
import 'package:mindmate/screens/welcome/splash_page.dart';
import 'package:mindmate/utils/sized_image.dart';

/// Decodes [provider] for real and returns the decoded pixel size.
Future<Size> decodedSize(WidgetTester tester, ImageProvider provider) async {
  late ui.Image image;
  await tester.runAsync(() async {
    final stream = provider.resolve(ImageConfiguration.empty);
    final done = Completer<void>();
    stream.addListener(
      ImageStreamListener((info, _) {
        image = info.image;
        done.complete();
      }, onError: (e, _) => done.completeError(e)),
    );
    await done.future;
  });
  return Size(image.width.toDouble(), image.height.toDouble());
}

void main() {
  group('coverDecodeSize', () {
    test('square source shrinks to the box', () {
      final s = coverDecodeSize(3000, 3000, 180);
      expect([s.width, s.height], [180, 180]);
    });

    test('landscape keeps its aspect; the short side fills the box', () {
      final s = coverDecodeSize(2400, 1350, 180);
      expect([s.width, s.height], [320, 180]);
    });

    test('portrait keeps its aspect; the short side fills the box', () {
      final s = coverDecodeSize(1350, 2400, 180);
      expect([s.width, s.height], [180, 320]);
    });

    test('never upscales a small image', () {
      final s = coverDecodeSize(168, 300, 180);
      expect([s.width, s.height], [168, 300]);
    });
  });

  testWidgets('the 4267x4267 splash logo is decoded at its drawn size', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SplashPage()));
    final image = tester.widget<Image>(find.byType(Image));
    final size = await decodedSize(tester, image.image);
    // 88 dp at the test's device pixel ratio (3.0) = 264 px, not 4267.
    final dpr = tester.view.devicePixelRatio;
    expect(size.width, (88 * dpr).ceil());
    expect(size.height, (88 * dpr).ceil());
  });

  testWidgets('every yoga thumbnail is decoded at tile size', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: YogaPage())),
    );
    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images, isNotEmpty);
    for (final image in images) {
      expect(image.image, isA<CoverResizeImage>());
    }
  });

  testWidgets('a 2400x1350 yoga photo is decoded for a 60 dp tile', (
    tester,
  ) async {
    late ImageProvider provider;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          provider = sizedAsset(
            context,
            'assets/elements/mountain_pose.jpg',
            60,
          );
          return const SizedBox();
        },
      ),
    );
    final size = await decodedSize(tester, provider);
    final side = (60 * tester.view.devicePixelRatio).ceil();
    final expected = coverDecodeSize(2400, 1350, side);
    expect(size.height, expected.height!.toDouble());
    expect(size.width, expected.width!.toDouble());
    expect(size.width, lessThan(2400));
  });
}
