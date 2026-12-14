import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/features/shell/dock.dart';

void main() {
  Future<List<DockTab>> pump(
    WidgetTester tester, {
    DockTab current = DockTab.today,
    Set<DockTab> badges = const {},
    VoidCallback? onIrene,
  }) async {
    final tapped = <DockTab>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: MmTheme.night(),
        home: Scaffold(
          bottomNavigationBar: Dock(
            current: current,
            onTab: tapped.add,
            onIrene: onIrene ?? () {},
            badges: badges,
          ),
        ),
      ),
    );
    return tapped;
  }

  testWidgets('four tabs and Irene in the middle', (tester) async {
    await pump(tester);
    for (final label in ['Today', 'Pattern', 'Practices', 'Me']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Talk to Irene'), findsOneWidget);
    final irene = tester.getCenter(find.bySemanticsLabel('Talk to Irene'));
    final pattern = tester.getCenter(find.text('Pattern'));
    final practices = tester.getCenter(find.text('Practices'));
    expect(irene.dx, greaterThan(pattern.dx));
    expect(irene.dx, lessThan(practices.dx));
  });

  testWidgets('the open tab shows a filled icon, the others outlines', (
    tester,
  ) async {
    await pump(tester, current: DockTab.pattern);
    expect(find.byIcon(Icons.insights), findsOneWidget);
    expect(find.byIcon(Icons.insights_outlined), findsNothing);
    expect(find.byIcon(Icons.wb_sunny_outlined), findsOneWidget);
    expect(find.byIcon(Icons.spa_outlined), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
    await pump(tester, current: DockTab.me);
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(find.byIcon(Icons.insights_outlined), findsOneWidget);
  });

  testWidgets('a dot shows where something is waiting, never on the open tab', (
    tester,
  ) async {
    await pump(tester, current: DockTab.pattern, badges: {DockTab.today});
    expect(find.byKey(const Key('dock-badge-today')), findsOneWidget);
    await pump(tester, current: DockTab.today, badges: {DockTab.today});
    expect(find.byKey(const Key('dock-badge-today')), findsNothing);
  });

  testWidgets('tapping a tab and the moon report it', (tester) async {
    var irene = 0;
    final tapped = await pump(tester, onIrene: () => irene++);
    await tester.tap(find.text('Practices'));
    await tester.tap(find.bySemanticsLabel('Talk to Irene'));
    expect(tapped, [DockTab.practices]);
    expect(irene, 1);
  });
}
