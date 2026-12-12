import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../constants/themes.dart';
import '../../screens/balance/journaling_page.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_phase.dart';
import '../../ui/sky_header.dart';
import '../../utils/sized_image.dart';
import '../checkin/checkin_store.dart';
import '../shell/dock.dart';
import 'guided_page.dart';
import 'practice_data.dart';
import 'practice_detail_page.dart';
import 'practice_widgets.dart';

/// Opens [p] in the right screen for its kind.
void openPractice(BuildContext context, Practice p) {
  final Widget page = switch (p.kind) {
    PracticeKind.breathing || PracticeKind.quiet => GuidedPage(practice: p),
    // The journal keeps its own screen (with its safety check) for now.
    PracticeKind.journal => Theme(
      data: AppThemes.lightTheme,
      child: const JournalingPage(),
    ),
    PracticeKind.yoga || PracticeKind.selfCare => PracticeDetailPage(
      practice: p,
    ),
  };
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}

/// The goal filter on Practices (null = all).
final practiceGoalProvider = StateProvider.autoDispose<PracticeGoal?>(
  (ref) => null,
);

/// Practices: one suggestion picked for how the person has been, then the
/// library, filtered by goal.
class PracticesPage extends ConsumerWidget {
  const PracticesPage({super.key, this.now});

  /// Today, for tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MmThemed(
      child: Builder(builder: (context) => _build(context, ref)),
    );
  }

  Widget _build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final goal = ref.watch(practiceGoalProvider);
    final effects = ref.watch(practiceEffectsProvider);
    final checkins = ref.watch(recentCheckinsProvider).valueOrNull ?? const [];
    final todayKey = checkinDay(now ?? DateTime.now());
    final todays = checkins.where((x) => x.day == todayKey).toList();
    final lastSleep = [
      for (final x in checkins.reversed)
        if (x.sleepHours != null) x.sleepHours!,
    ];
    final suggestion = suggestPractice(
      effects: effects,
      lastSleepHours: lastSleep.isEmpty ? null : lastSleep.first,
      todayMood: todays.isEmpty ? null : todays.first.mood,
    );
    final list = [
      for (final p in practiceLibrary)
        if (goal == null || p.goal == goal) p,
    ];

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: Dock.height + 24),
        children: [
          SkyHeader(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 28),
                Text('Practices', style: text.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  'Small things that help. Pick one that fits right now.',
                  style: TextStyle(color: c.muted, fontSize: 14),
                ),
              ],
            ),
          ),
          // The first card rises into the sky, as on Today.
          Transform.translate(
            offset: const Offset(0, -26),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Featured(suggestion: suggestion),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final g in [null, ...PracticeGoal.values])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _GoalChip(
                              label: g?.label ?? 'All',
                              selected: goal == g,
                              onTap: () =>
                                  ref.read(practiceGoalProvider.notifier).state =
                                      g,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  MmCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < list.length; i++)
                          _Row(
                            practice: list[i],
                            first: i == 0,
                            helped: effects[list[i].id],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Featured extends StatelessWidget {
  const _Featured({required this.suggestion});

  final Suggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final night = c.shadow.isEmpty;
    final p = suggestion.practice;
    final fg = night ? c.text : const Color(0xFF15162E);
    return Container(
      height: 190,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: night
              ? const [Color(0xFF1F1C4E), Color(0xFF3B2F6E)]
              : const [Color(0xFFD9D4F6), Color(0xFFFBD8C3)],
        ),
        boxShadow: c.shadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => openPractice(context, p),
          child: Stack(
            children: [
              const Positioned(
                right: 26,
                top: 22,
                child: MoonPhase(level: 4, size: 50),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestion.reason.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: fg.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.name,
                      style: Theme.of(
                        context,
                      ).textTheme.headlineMedium?.copyWith(color: fg),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${p.minutes} min · ${p.goal.label}',
                            style: TextStyle(
                              fontSize: 13,
                              color: fg.withValues(alpha: 0.75),
                            ),
                          ),
                        ),
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: night
                                ? const Color(0xFFF1EFFF)
                                : const Color(0xFF1C1D45),
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            semanticLabel: 'Start ${p.name}',
                            color: night
                                ? const Color(0xFF0E0F22)
                                : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalChip extends StatelessWidget {
  const _GoalChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.button : c.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.button : c.line),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? c.onButton : c.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.practice, required this.first, this.helped});

  final Practice practice;
  final bool first;
  final (int, double)? helped;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final p = practice;
    final details = [
      if (p.otherName != null) p.otherName!,
      p.goal.label,
      '${p.minutes} min',
    ].join(' · ');
    final h = helped;
    return InkWell(
      onTap: () => openPractice(context, p),
      child: Container(
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: c.line)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 44,
                height: 44,
                child: p.image != null
                    ? Image(
                        image: sizedAsset(context, p.image!, 44),
                        fit: BoxFit.cover,
                      )
                    : ColoredBox(
                        color: c.surface2,
                        child: Icon(goalIcon(p.goal), color: c.accent),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.muted),
                  ),
                  if (h != null && h.$1 >= 3 && h.$2 > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        'Lifted your mood ${h.$1} times',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.accent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: c.faint),
          ],
        ),
      ),
    );
  }
}
