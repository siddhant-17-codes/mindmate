import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_colors.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/ui/mm_button.dart';
import 'package:mindmate/ui/mm_card.dart';
import 'package:mindmate/ui/mm_logo.dart';
import 'package:mindmate/ui/moon_phase.dart';
import 'package:mindmate/ui/sky_header.dart';

class _MemoryStore implements ThemeModeStore {
  String? value;

  @override
  String? read() => value;

  @override
  void write(String v) => value = v;
}

void main() {
  for (final entry in {'night': MmTheme.night(), 'day': MmTheme.day()}.entries) {
    testWidgets('building blocks render in ${entry.key}', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: entry.value,
          home: Scaffold(
            body: ListView(
              children: [
                const SkyHeader(height: 160, child: MmBrand()),
                MmButton.primary(label: 'Save', onPressed: () => taps++),
                MmButton.secondary(label: 'Later', onPressed: () {}),
                MmButton.google(onPressed: () {}),
                const MmButton.primary(label: 'Busy', onPressed: null, busy: true),
                const MmCard(child: Text('Card')),
                Row(
                  children: [
                    for (var level = 0; level <= 5; level++)
                      MoonPhase(level: level),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('MindMate'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.byType(MoonPhase), findsNWidgets(6));
      await tester.tap(find.text('Save'));
      expect(taps, 1);
    });
  }

  test('each theme carries its colour set', () {
    expect(MmTheme.night().extension<MmColors>(), MmColors.night);
    expect(MmTheme.day().extension<MmColors>(), MmColors.day);
    expect(MmTheme.night().brightness, Brightness.dark);
    expect(MmTheme.day().brightness, Brightness.light);
  });

  test('moon levels run from new to full', () {
    expect(MoonPhasePainter.litFor(1), 0);
    expect(MoonPhasePainter.litFor(3), 0.5);
    expect(MoonPhasePainter.litFor(5), 1);
  });

  test('theme mode defaults to Night and remembers the choice', () {
    final store = _MemoryStore();
    final container = ProviderContainer(
      overrides: [themeModeStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.dark);
    container.read(themeModeProvider.notifier).set(ThemeMode.light);
    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(store.value, 'day');

    final again = ProviderContainer(
      overrides: [themeModeStoreProvider.overrideWithValue(store)],
    );
    addTearDown(again.dispose);
    expect(again.read(themeModeProvider), ThemeMode.light);
  });

  test('every text style names its font, so Android never falls back', () {
    for (final theme in [MmTheme.night(), MmTheme.day()]) {
      final t = theme.textTheme;
      final styles = {
        'displayLarge': t.displayLarge, 'displayMedium': t.displayMedium,
        'displaySmall': t.displaySmall, 'headlineLarge': t.headlineLarge,
        'headlineMedium': t.headlineMedium, 'headlineSmall': t.headlineSmall,
        'titleLarge': t.titleLarge, 'titleMedium': t.titleMedium,
        'titleSmall': t.titleSmall, 'bodyLarge': t.bodyLarge,
        'bodyMedium': t.bodyMedium, 'bodySmall': t.bodySmall,
        'labelLarge': t.labelLarge, 'labelMedium': t.labelMedium,
        'labelSmall': t.labelSmall,
      };
      styles.forEach((name, style) {
        expect(
          [MmTheme.sans, MmTheme.serif],
          contains(style?.fontFamily),
          reason: name,
        );
      });
    }
  });
}
