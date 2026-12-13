import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_image.dart';
import '../../ui/sky_header.dart';
import '../checkin/checkin_store.dart';
import '../shell/dock.dart';
import '../write/write_home_page.dart';
import 'audio.dart';
import 'breathing_page.dart';
import 'moment_page.dart';
import 'move_page.dart';
import 'music_widgets.dart';
import 'pose_image.dart';
import 'poses_page.dart';
import 'practice_data.dart';
import 'practice_widgets.dart';
import 'quiet_page.dart';

/// Opens [p] in the right screen for its kind. Completes with true when
/// the practice was finished.
Future<bool?> openPractice(BuildContext context, Practice p) {
  final Widget page = switch (p.kind) {
    PracticeKind.breathing => BreathingPage(practice: p),
    PracticeKind.quiet => QuietPage(practice: p),
    PracticeKind.yoga || PracticeKind.flow => MovePage(practice: p),
    PracticeKind.journal => const WriteHomePage(),
  };
  return Navigator.of(
    context,
  ).push<bool>(MaterialPageRoute(builder: (_) => page));
}

Future<bool?> openMoment(BuildContext context, Moment m) => Navigator.of(
  context,
).push<bool>(MaterialPageRoute(builder: (_) => MomentPage(moment: m)));

/// Practices. First "What's happening right now?": tap a real moment and a
/// guided session begins. Then what has worked for this person, the music,
/// and the toolkit for anyone who knows what they want: Breathe, Move,
/// Rest and reflect.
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
    final checkins = ref.watch(recentCheckinsProvider).valueOrNull ?? const [];
    final todayKey = checkinDay(at);
    final todays = checkins.where((x) => x.day == todayKey).toList();
    final forNow = momentForNow(
      hour: at.hour,
      todayMood: todays.isEmpty ? null : todays.first.mood,
    );
    final works = whatWorks(ref.watch(practiceEffectsProvider));
    final move = practicesIn(PracticeSection.move);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: Dock.height + 90),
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
                  "Tell me what's happening. I'll guide you through it.",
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
                  _MomentsCard(forNow: forNow),
                  const SectionHeading(
                    title: 'What works for you',
                    subtitle: 'From your Better, Same or Worse after each one.',
                  ),
                  _WhatWorks(works: works),
                  const SectionHeading(
                    title: 'Music',
                    subtitle: 'Made for MindMate. Plays while you use the app.',
                  ),
                  const _MusicShelf(),
                  const SizedBox(height: 14),
                  const _NatureRow(),
                  SectionHeading(
                    title: PracticeSection.breathe.title,
                    subtitle: 'Starts at once. Follow the moon.',
                  ),
                  for (final p in practicesIn(PracticeSection.breathe)) ...[
                    _BreathRow(practice: p),
                    const SizedBox(height: 10),
                  ],
                  SectionHeading(
                    title: PracticeSection.move.title,
                    subtitle: PracticeSection.move.subtitle,
                    onSeeAll: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PosesPage()),
                    ),
                  ),
                  SizedBox(
                    height: 210,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      children: [
                        for (final (i, p) in move
                            .where((p) => p.kind == PracticeKind.flow)
                            .indexed) ...[
                          if (i > 0) const SizedBox(width: 12),
                          _FlowCard(practice: p),
                        ],
                      ],
                    ),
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MomentsCard extends StatelessWidget {
  const _MomentsCard({required this.forNow});

  final Moment? forNow;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return MmCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              "What's happening right now?",
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Tap one. A few minutes, guided, with music.',
              style: TextStyle(color: c.muted, fontSize: 13),
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final m in moments)
                    SizedBox(
                      width: w,
                      child: _MomentTile(moment: m, now: m.id == forNow?.id),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MomentTile extends StatelessWidget {
  const _MomentTile({required this.moment, required this.now});

  final Moment moment;
  final bool now;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Semantics(
      button: true,
      label: '${moment.title}, ${moment.durationLabel}',
      excludeSemantics: true,
      child: Material(
        color: c.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: now ? c.accent : c.line, width: now ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openMoment(context, moment),
          // Every tile the same height, whatever the length of its name.
          child: Container(
            height: 72,
            padding: const EdgeInsets.fromLTRB(12, 0, 10, 0),
            child: Row(
              children: [
                Icon(momentIcon(moment.id), color: c.moonLit, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        moment.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        now ? 'Now · ${moment.durationLabel}' : moment.durationLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: now ? c.accent : c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WhatWorks extends StatelessWidget {
  const _WhatWorks({required this.works});

  final List<(String, int, double)> works;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    if (works.isEmpty) {
      return MmCard(
        child: Row(
          children: [
            Icon(Icons.insights_rounded, color: c.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Still learning. After each practice, one tap tells MindMate '
                'if it helped. What works best for you will show here.',
                style: TextStyle(color: c.muted, height: 1.45, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }
    return MmCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, (id, better, _)) in works.take(4).indexed)
            _WorksRow(id: id, better: better, first: i == 0),
        ],
      ),
    );
  }
}

class _WorksRow extends StatelessWidget {
  const _WorksRow({required this.id, required this.better, required this.first});

  final String id;
  final int better;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final moment = momentById(id);
    final practice = moment == null ? practiceById(id) : null;
    if (moment == null && practice == null) return const SizedBox.shrink();
    final name = moment?.title ?? practice!.name;
    return InkWell(
      onTap: () => moment != null
          ? openMoment(context, moment)
          : openPractice(context, practice!),
      child: Container(
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: c.line)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            if (practice != null)
              PracticeArt(practice: practice, size: 40, radius: 12)
            else
              SizedBox.square(
                dimension: 40,
                child: Icon(momentIcon(moment!.id), color: c.moonLit),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    'You felt better $better ${better == 1 ? 'time' : 'times'}',
                    style: TextStyle(color: c.accent, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.play_arrow_rounded, color: c.muted),
          ],
        ),
      ),
    );
  }
}

/// The music, as a carousel: the track in the middle is whole, the ones on
/// either side are half hidden and a little smaller. It scrolls sideways and
/// loops, so there is no end to reach. Tap the middle one to play it, a
/// side one to bring it to the middle.
class _MusicShelf extends ConsumerStatefulWidget {
  const _MusicShelf();

  @override
  ConsumerState<_MusicShelf> createState() => _MusicShelfState();
}

class _MusicShelfState extends ConsumerState<_MusicShelf> {
  // Start far from zero so it can be swiped back as well as forward.
  static final _start = tracks.length * 500;
  final _controller = PageController(viewportFraction: 0.5, initialPage: _start);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _page => _controller.hasClients
      ? (_controller.page ?? _start.toDouble())
      : _start.toDouble();

  void _tap(int index, Track t) {
    if (index != _page.round()) {
      _controller.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    final music = ref.read(musicProvider);
    if (music.track?.id != t.id) music.play(t, from: tracks);
    NowPlayingPage.open(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final music = ref.watch(musicProvider);
    return Column(
      children: [
        SizedBox(
          height: 214,
          child: PageView.builder(
            key: const Key('music-carousel'),
            controller: _controller,
            itemBuilder: (context, index) {
              final t = tracks[index % tracks.length];
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final away = (_page - index).abs().clamp(0.0, 1.0);
                  final centre = _page.round() == index;
                  return Semantics(
                    button: true,
                    label: centre
                        ? 'Play ${t.title}, ${t.mood.label}'
                        : 'Show ${t.title}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _tap(index, t),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Opacity(
                          opacity: 1 - 0.45 * away,
                          child: Transform.scale(
                            scale: 1 - 0.16 * away,
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: 148,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Stack(
                                    children: [
                                      CoverArt(track: t, size: 148),
                                      Positioned(
                                        right: 8,
                                        bottom: 8,
                                        child: Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: c.button,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            music.track?.id == t.id &&
                                                    music.playing
                                                ? Icons.graphic_eq_rounded
                                                : Icons.play_arrow_rounded,
                                            color: c.onButton,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  // Only the middle track shows its name;
                                  // the half-hidden ones show just the cover.
                                  Opacity(
                                    opacity: (1 - away * 2).clamp(0.0, 1.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          t.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          '${t.mood.label} · ${t.lengthLabel}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: c.muted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final on = _page.round() % tracks.length;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < tracks.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: i == on ? 16 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == on ? c.accent : c.line,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _NatureRow extends ConsumerWidget {
  const _NatureRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final music = ref.watch(musicProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NATURE SOUNDS · ON THEIR OWN OR UNDER THE MUSIC',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: c.faint,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final l in natureLayers)
              Semantics(
                button: true,
                selected: music.layer == l.id,
                child: Material(
                  color: music.layer == l.id ? c.button : c.surface2,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () =>
                        music.setLayer(music.layer == l.id ? null : l.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _layerIcon(l.id),
                            size: 16,
                            color: music.layer == l.id ? c.onButton : c.muted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: music.layer == l.id ? c.onButton : c.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  static IconData _layerIcon(String id) => switch (id) {
    'rain' => Icons.water_drop_outlined,
    'ocean' => Icons.waves_rounded,
    'night' => Icons.nightlight_outlined,
    'bowls' => Icons.radio_button_unchecked,
    'drone' => Icons.graphic_eq_rounded,
    _ => Icons.blur_on_rounded,
  };
}

class _BreathRow extends StatelessWidget {
  const _BreathRow({required this.practice});

  final Practice practice;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final b = breathPattern(practice.pattern!);
    return MmCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      onTap: () => openPractice(context, practice),
      child: Row(
        children: [
          const MoonImage(size: 46, glow: 0.35),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        practice.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (b.harder) ...[
                      const SizedBox(width: 8),
                      const Tag('Harder'),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(b.summary, style: TextStyle(color: c.muted, fontSize: 12.5)),
                const SizedBox(height: 2),
                Text(
                  practice.description,
                  style: TextStyle(color: c.faint, fontSize: 12, height: 1.35),
                ),
              ],
            ),
          ),
          Icon(Icons.play_circle_fill_rounded, color: c.button, size: 34),
        ],
      ),
    );
  }
}

class _FlowCard extends StatelessWidget {
  const _FlowCard({required this.practice});

  final Practice practice;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final p = practice;
    return SizedBox(
      width: 250,
      child: MmCard(
        padding: EdgeInsets.zero,
        onTap: () => openPractice(context, p),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 128,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.skyTop, c.surface2],
                ),
              ),
              child: Center(
                child: PoseImage(pose: p.flow.first.pose, size: 124, playing: false),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    '${p.flow.length} poses · ${p.durationLabel}',
                    style: TextStyle(color: c.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    p.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.faint, fontSize: 12),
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

class _RestCard extends StatelessWidget {
  const _RestCard({required this.practice});

  final Practice practice;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final p = practice;
    return MmCard(
      padding: const EdgeInsets.all(14),
      onTap: () => openPractice(context, p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PracticeArt(practice: p, size: 48, radius: 14),
          const SizedBox(height: 10),
          Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            p.description,
            maxLines: 3,
            style: TextStyle(color: c.muted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}
