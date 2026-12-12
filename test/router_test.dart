import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/router.dart';

void main() {
  final paths = appRoutes.map((r) => r.path).toList();

  test('route paths are unique', () {
    expect(paths.toSet(), hasLength(paths.length));
  });

  test('every path the app navigates to has a route', () {
    final used = <String, String>{};
    final pattern = RegExp(
      r'''(?:Nav\.(?:push|replace|clearTo)\(|route(?:Name)?:\s*|=> )['"](/[^'"]*)['"]''',
    );
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final line in file.readAsLinesSync()) {
        if (line.trimLeft().startsWith('//')) continue;
        for (final m in pattern.allMatches(line)) {
          used[m.group(1)!] = file.path;
        }
      }
    }
    expect(used, isNotEmpty);
    for (final entry in used.entries) {
      expect(paths, contains(entry.key), reason: 'used in ${entry.value}');
    }
  });
}
