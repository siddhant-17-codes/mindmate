import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/me/licences_page.dart';

class _Store implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

const _mit =
    'MIT License\n\nPermission is hereby granted, free of charge, to any person '
    'obtaining a copy of this software.';
const _bsd =
    'Redistribution and use in source and binary forms, with or without '
    'modification, are permitted.';

Stream<LicenseEntry> _entries() => Stream.fromIterable([
  const LicenseEntryWithLineBreaks(['zebra_kit'], _mit),
  const LicenseEntryWithLineBreaks(['alpha_kit'], _bsd),
  const LicenseEntryWithLineBreaks(['alpha_kit'], _mit),
]);

void main() {
  test('licenceKind names the common licences', () {
    expect(licenceKind(_mit), 'MIT');
    expect(licenceKind(_bsd), 'BSD');
    expect(licenceKind('Apache License\nVersion 2.0'), 'Apache 2.0');
    expect(licenceKind('something unusual'), 'Other');
  });

  test('collectLicences groups by library and sorts by name', () async {
    final all = await collectLicences(_entries());
    expect([for (final p in all) p.name], ['alpha_kit', 'zebra_kit']);
    expect(all.first.texts, hasLength(2));
    expect(all.first.kinds, ['BSD', 'MIT']);
    expect(all.first.kindLabel, 'BSD · MIT');
    expect(all.last.kindLabel, 'MIT');
  });

  testWidgets('lists libraries, filters them and opens the full text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeStoreProvider.overrideWithValue(_Store()),
          licenceSourceProvider.overrideWithValue(_entries()),
        ],
        child: MaterialApp(theme: MmTheme.night(), home: const LicencesPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Open-source licences'), findsOneWidget);
    expect(find.text('2 libraries'), findsOneWidget);
    expect(find.text('alpha_kit'), findsOneWidget);
    expect(find.text('zebra_kit'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zeb');
    await tester.pump();
    expect(find.text('alpha_kit'), findsNothing);
    await tester.enterText(find.byType(TextField), 'nothing');
    await tester.pump();
    expect(find.text('No library has that name.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'alpha');
    await tester.pump();
    await tester.tap(find.byKey(const Key('licence-alpha_kit')));
    await tester.pumpAndSettle();
    expect(find.text('2 licence texts · BSD · MIT'), findsOneWidget);
    expect(find.text('Licence 1 of 2'), findsOneWidget);
    expect(find.textContaining('Redistribution and use'), findsOneWidget);
  });
}
