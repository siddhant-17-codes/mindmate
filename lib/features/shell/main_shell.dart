import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/nav.dart';
import '../../constants/themes.dart';
import '../../screens/main/balance_page.dart';
import '../../ui/mm_themed.dart';
import '../me/me_page.dart';
import '../pattern/pattern_page.dart';
import '../today/today_page.dart';
import 'dock.dart';

/// The signed-in home: Today, Pattern, Practices and Me, with the dock.
///
/// Practices is the older screen and keeps its old look until it is
/// redesigned.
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
      DockTab.practices => Theme(
        data: AppThemes.lightTheme,
        child: const BalancePage(),
      ),
      DockTab.me => const MePage(),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(shellTabProvider);
    void go(DockTab t) => ref.read(shellTabProvider.notifier).state = t;
    return MmThemed(
      child: PopScope(
        canPop: tab == DockTab.today,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) go(DockTab.today);
        },
        child: Scaffold(
          // Redesigned tabs scroll under the floating dock; the older
          // screen stops above it so nothing hides behind it.
          extendBody: tab != DockTab.practices,
          body: IndexedStack(
            index: DockTab.values.indexOf(tab),
            children: [for (final t in DockTab.values) _page(t)],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Dock(
              current: tab,
              onTab: go,
              onIrene: () => Nav.push('/chat'),
            ),
          ),
        ),
      ),
    );
  }
}
