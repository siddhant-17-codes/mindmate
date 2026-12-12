import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../constants/themes.dart';
import '../../screens/balance/journaling_page.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import '../../ui/sky_header.dart';
import '../checkin/checkin_store.dart';
import '../shell/dock.dart';
import 'breathing_page.dart';
import 'move_page.dart';
import 'plan_page.dart';
import 'pose_figure.dart';
import 'poses_page.dart';
import 'practice_data.dart';
import 'practice_widgets.dart';
import 'quiet_page.dart';
import 'small_act_page.dart';
import 'sound_page.dart';

/// Opens [p] in the right screen for its kind. Completes with true when
/// the practice was finished.
Future<bool?> openPractice(BuildContext context, Practice p) {
  final Widget page = switch (p.kind) {
    PracticeKind.breathing => BreathingPage(practice: p),
    PracticeKind.quiet => QuietPage(practice: p),
    PracticeKind.sound => SoundPage(practice: p),
    PracticeKind.yoga || PracticeKind.flow => MovePage(practice: p),
    // The journal keeps its own screen (with its safety check) for now.
    PracticeKind.journal => Theme(
      data: AppThemes.lightTheme,
      child: const JournalingPage(),
    ),
    PracticeKind.smallAct => SmallActPage(practice: p),
  };
  return Navigator.of(
    context,
  ).push<bool>(MaterialPageRoute(builder: (_) => page));
}

/// Practices. "How do you want to feel?" first (a short plan for each
/// goal), one practice picked for you, then everything in sections:
/// Breathe, Move, Listen, Rest and reflect, Small acts.
class PracticesPage extends ConsumerWidget {
  const PracticesPage({super.key, this.now});

  /// Now, for tests.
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
    final at = now ?? DateTime.now();
    final effects = ref.watch(practiceEffectsProvider);
    final checkins = ref.watch(recentCheckinsProvider).valueOrNull ?? const [];
    final todayKey = checkinDay(at);
    final todays = checkins.where((x) => x.day == todayKey).toList();
    final lastSleep = [
      for (final x in checkins.reversed)
        if (x.sleepHours != null) x.sleepHours!,
    ];
    final suggestion = suggestPractice(
      effects: effects,
      lastSleepHours: lastSleep.isEmpty ? null : lastSleep.first,
      todayMood: todays.isEmpty ? null : todays.first.mood,
      hour: at.hour,
    );
    String? helped(Practice p) {
      final e = effects[p.id];
      return e != null && e.$1 >= 3 && e.$2 > 0
          ? 'Helped you ${e.$1} times'
          : null;
    }

    final move = practicesIn(PracticeSection.move);
    final flows = [
      for (final p in move)
        if (p.kind == PracticeKind.flow) p,
    ];
    final poses = [
      for (final p in move)
        if (p.kind == PracticeKind.yoga) p,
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
                  'Start with how you want to feel, or pick anything below.',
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
                  const _FeelCard(),
                  const SizedBox(height: 12),
                  _Featured(suggestion: suggestion),
                  SectionHeading(
                    title: PracticeSection.breathe.title,
                    subtitle: PracticeSection.breathe.subtitle,
                  ),
                  _Carousel(
                    height: 168,
                    children: [
                      for (final p in practicesIn(PracticeSection.breathe))
                        _BreathCard(practice: p, helped: helped(p)),
                    ],
                  ),
                  SectionHeading(
                    title: PracticeSection.move.title,
                    subtitle: PracticeSection.move.subtitle,
                    onSeeAll: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PosesPage()),
                    ),
                  ),
                  _Carousel(
                    height: 196,
                    children: [
                      for (final p in flows)
                        _FlowCard(practice: p, helped: helped(p)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Carousel(
                    height: 160,
                    children: [
                      for (final p in poses) _PoseCard(practice: p),
                    ],
                  ),
                  SectionHeading(
                    title: PracticeSection.listen.title,
                    subtitle: PracticeSection.listen.subtitle,
                  ),
                  _Carousel(
                    height: 120,
                    children: [
                      for (final p in practicesIn(PracticeSection.listen))
                        _SoundCard(practice: p),
                    ],
                  ),
                  SectionHeading(
                    title: PracticeSection.rest.title,
                    subtitle: PracticeSection.rest.subtitle,
                  ),
                  Row(
                    children: [
                      for (final (i, p)
                          in practicesIn(PracticeSection.rest).indexed) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(child: _RestCard(practice: p)),
                      ],
                    ],
                  ),
                  SectionHeading(
                    title: PracticeSection.smallActs.title,
                    subtitle: PracticeSection.smallActs.subtitle,
                  ),
                  MmCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, p)
                            in practicesIn(PracticeSection.smallActs).indexed)
                          _ActRow(
                            practice: p,
                            first: i == 0,
                            helped: helped(p),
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

/// "How do you want to feel?": four goals, each opening a short plan.
class _FeelCard extends StatelessWidget {
  const _FeelCard();

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    Widget tile(FeelPlan plan) => Material(
      color: c.surface2,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PlanPage(plan: plan)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              Icon(goalIcon(plan.goal), size: 22, color: c.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${(plan.seconds / 60).round()} min plan',
                      style: TextStyle(fontSize: 12, color: c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return MmCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'HOW DO YOU WANT TO FEEL?',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
              color: c.faint,
            ),
          ),
          const SizedBox(height: 12),
          for (var row = 0; row < 2; row++) ...[
            if (row > 0) const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: tile(feelPlans[row * 2])),
                const SizedBox(width: 8),
                Expanded(child: tile(feelPlans[row * 2 + 1])),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One practice picked for the person, with why.
class _Featured extends StatelessWidget {
  const _Featured({required this.suggestion});

  final Suggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final p = suggestion.practice;
    return MmCard(
      padding: const EdgeInsets.all(12),
      onTap: () => openPractice(context, p),
      child: Row(
        children: [
          PracticeArt(practice: p, size: 64, radius: 18),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PICKED FOR YOU · ${suggestion.reason.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: c.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${p.kind.section.title} · ${p.durationLabel}',
                  style: TextStyle(fontSize: 13, color: c.muted),
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: c.button),
            child: Icon(
              Icons.play_arrow_rounded,
              color: c.onButton,
              semanticLabel: 'Start ${p.name}',
            ),
          ),
        ],
      ),
    );
  }
}

/// A sideways list that runs to the screen edges.
class _Carousel extends StatelessWidget {
  const _Carousel({required this.height, required this.children});

  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: OverflowBox(
        maxWidth: MediaQuery.sizeOf(context).width,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: children.length,
          separatorBuilder: (context, i) => const SizedBox(width: 12),
          itemBuilder: (_, i) => children[i],
        ),
      ),
    );
  }
}

class _BreathCard extends StatelessWidget {
  const _BreathCard({required this.practice, this.helped});

  final Practice practice;
  final String? helped;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final b = breathPattern(practice.pattern!);
    return SizedBox(
      width: 178,
      child: MmCard(
        padding: const EdgeInsets.all(14),
        onTap: () => openPractice(context, practice),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PracticeArt(practice: practice, size: 44, radius: 14),
                const Spacer(),
                if (b.harder) const Tag('Harder'),
              ],
            ),
            const Spacer(),
            Text(
              practice.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 3),
            Text(
              b.summary,
              maxLines: 2,
              style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.35),
            ),
            if (helped != null) ...[
              const SizedBox(height: 6),
              Tag(helped!, strong: true),
            ],
          ],
        ),
      ),
    );
  }
}

class _FlowCard extends StatelessWidget {
  const _FlowCard({required this.practice, this.helped});

  final Practice practice;
  final String? helped;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final p = practice;
    return SizedBox(
      width: 236,
      child: MmCard(
        padding: EdgeInsets.zero,
        onTap: () => openPractice(context, p),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [c.skyTop, c.surface2],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 4),
                child: Row(
                  children: [
                    // The first three poses, side by side.
                    for (final s in p.flow.take(3))
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: PoseFigure(pose: s.pose),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    helped ??
                        '${p.flow.length} poses · ${p.durationLabel} · '
                            '${p.goal.label}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: helped != null ? c.accent : c.muted,
                      fontWeight: helped != null ? FontWeight.w700 : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PoseCard extends StatelessWidget {
  const _PoseCard({required this.practice});

  final Practice practice;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return SizedBox(
      width: 112,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openPractice(context, practice),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PracticeArt(practice: practice, size: 112, radius: 16),
            const SizedBox(height: 6),
            Text(
              practice.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            Text(
              practice.durationLabel,
              style: TextStyle(fontSize: 11.5, color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoundCard extends StatelessWidget {
  const _SoundCard({required this.practice});

  final Practice practice;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return SizedBox(
      width: 84,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => openPractice(context, practice),
        child: Column(
          children: [
            Stack(
              children: [
                PracticeArt(practice: practice, size: 84, radius: 42),
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.button,
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 18,
                      color: c.onButton,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              practice.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _RestCard extends StatelessWidget {
  const _RestCard({required this.practice});

  final Practice practice;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return MmCard(
      padding: const EdgeInsets.all(14),
      onTap: () => openPractice(context, practice),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PracticeArt(practice: practice, size: 48, radius: 14),
          const SizedBox(height: 12),
          Text(
            practice.name,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          Text(
            practice.kind == PracticeKind.quiet
                ? '1 to 10 min'
                : practice.durationLabel,
            style: TextStyle(fontSize: 12.5, color: c.muted),
          ),
        ],
      ),
    );
  }
}

class _ActRow extends StatelessWidget {
  const _ActRow({required this.practice, required this.first, this.helped});

  final Practice practice;
  final bool first;
  final String? helped;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final p = practice;
    return InkWell(
      onTap: () => openPractice(context, p),
      child: Container(
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: c.line)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Icon(practiceIcon(p), color: c.accent, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    helped ?? p.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: helped != null ? c.accent : c.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              p.durationLabel,
              style: TextStyle(fontSize: 12, color: c.faint),
            ),
          ],
        ),
      ),
    );
  }
}
