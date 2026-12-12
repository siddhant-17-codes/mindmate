import 'package:flutter/material.dart';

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
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initial = DockTab.today, this.pages});

  final DockTab initial;

  /// Replaces the tab screens (tests).
  final Map<DockTab, Widget>? pages;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late DockTab _tab = widget.initial;

  Widget _page(DockTab tab) {
    final given = widget.pages?[tab];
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
  Widget build(BuildContext context) {
    final redesigned = _tab != DockTab.practices;
    return MmThemed(
      child: PopScope(
        canPop: _tab == DockTab.today,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _tab = DockTab.today);
        },
        child: Scaffold(
          // Redesigned tabs scroll under the floating dock; the older
          // screens stop above it so nothing hides behind it.
          extendBody: redesigned,
          body: IndexedStack(
            index: DockTab.values.indexOf(_tab),
            children: [for (final t in DockTab.values) _page(t)],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Dock(
              current: _tab,
              onTab: (t) => setState(() => _tab = t),
              onIrene: () => Nav.push('/chat'),
            ),
          ),
        ),
      ),
    );
  }
}
