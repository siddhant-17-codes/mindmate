import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time, updated at the start of every minute.
///
/// Each tick waits until the next whole minute measured from the real clock,
/// so it never drifts, and a phone waking from sleep catches up at once.
Stream<DateTime> minuteClock({DateTime Function() now = DateTime.now}) {
  late final StreamController<DateTime> controller;
  Timer? timer;

  void schedule() {
    final t = now();
    final next = DateTime(t.year, t.month, t.day, t.hour, t.minute + 1);
    timer = Timer(next.difference(t), () {
      controller.add(now());
      schedule();
    });
  }

  controller = StreamController<DateTime>(
    onListen: () {
      controller.add(now());
      schedule();
    },
    onCancel: () => timer?.cancel(),
  );
  return controller.stream;
}

/// The time shown on screens that display it (Today).
final clockProvider = StreamProvider<DateTime>((ref) => minuteClock());
