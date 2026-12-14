import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mindmate_core/mindmate_core.dart';

import '../../app/nav.dart';
import '../../ui/mm_themed.dart';
import '../checkin/checkin_store.dart';
import '../me/me_page.dart';
import '../reminders/reminders.dart';
import '../pattern/pattern_page.dart';
import '../practices/music_widgets.dart';
import '../practices/practices_page.dart';
import '../today/today_page.dart';
import 'dock.dart';

/// The signed-in home: Today, Pattern, Practices and Me, with the dock.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, this.pages});

  /// Replaces the tab screens (tests).
  final Map<DockTab, Widget>? pages;

  Widget _page(DockTab tab) {
    final given = pages?[tab];
    if (given != null) return given;
    return switch (tab) {
      DockTab.today => const TodayPage(),
      DockTab.pattern => const PatternPage(),
      DockTab.practices => const PracticesPage(),
      DockTab.me => const MePage(),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(shellTabProvider);
    // Keep the daily reminder in step with whether today's check-in is done.
    final today = checkinDay(DateTime.now());
    final checkedIn = (ref.watch(recentCheckinsProvider).valueOrNull ?? const [])
        .any((x) => x.day == today);
    ref.watch(reminderSyncProvider(checkedIn));
    void go(DockTab t) => ref.read(shellTabProvider.notifier).state = t;
    return MmThemed(
      child: PopScope(
        canPop: tab == DockTab.today,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) go(DockTab.today);
        },
        child: Scaffold(
          // Every tab scrolls under the floating dock.
          extendBody: true,
          body: IndexedStack(
            index: DockTab.values.indexOf(tab),
            children: [for (final t in DockTab.values) _page(t)],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // While music or a sound plays, its controls sit above the dock.
                const MiniPlayer(),
                Dock(
                  current: tab,
                  badges: {if (!checkedIn) DockTab.today},
                  onTab: go,
                  onIrene: () => Nav.push('/chat'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
