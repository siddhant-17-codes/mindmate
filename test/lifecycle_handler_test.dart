import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/services/lifecycle_handler.dart';

void main() {
  test('the resume callback runs on resume only', () async {
    final seen = <AppLifecycleState>[];
    late AppLifecycleState current;
    final handler = LifecycleEventHandler(
      resumeCallBack: () async => seen.add(current),
    );
    for (final state in AppLifecycleState.values) {
      current = state;
      await handler.didChangeAppLifecycleState(state);
    }
    // Pulling down the notification shade (inactive) or switching apps
    // (paused, hidden) must not run "back from the background" logic.
    expect(seen, [AppLifecycleState.resumed]);
  });
}
