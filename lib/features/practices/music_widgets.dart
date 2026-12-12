import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_image.dart';
import 'audio.dart';

/// A track's cover: its own night sky (colour from the track), a field of
/// stars and the moon, placed differently for every track.
class CoverArt extends StatelessWidget {
  const CoverArt({super.key, required this.track, required this.size, this.radius = 18});

  final Track track;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final seed = track.id.codeUnits.fold(7, (a, c) => a * 31 + c);
    final r = math.Random(seed);
    final top = HSLColor.fromAHSL(1, track.hue, 0.42, 0.30).toColor();
    final bottom =
        HSLColor.fromAHSL(1, (track.hue + 24) % 360, 0.5, 0.10).toColor();
    final moon = size * (0.34 + r.nextDouble() * 0.14);
    final mx = size * (0.18 + r.nextDouble() * 0.5);
    final my = size * (0.12 + r.nextDouble() * 0.28);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [top, bottom],
                    ),
                  ),
                ),
              ),
              Positioned.fill(child: CustomPaint(painter: _Stars(seed))),
              Positioned(
                left: mx,
                top: my,
                child: MoonImage(size: moon, glow: 0.55),
              ),
              // A low hill line, so every cover is a little landscape.
              Positioned.fill(
                child: CustomPaint(painter: _Hills(seed, bottom)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stars extends CustomPainter {
  _Stars(this.seed);
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed + 1);
    final paint = Paint()..color = Colors.white;
    for (var i = 0; i < 26; i++) {
      final o = Offset(r.nextDouble() * size.width, r.nextDouble() * size.height * 0.7);
      paint.color = Colors.white.withValues(alpha: 0.25 + r.nextDouble() * 0.6);
      canvas.drawCircle(o, size.width * (0.003 + r.nextDouble() * 0.006), paint);
    }
  }

  @override
  bool shouldRepaint(_Stars old) => old.seed != seed;
}

class _Hills extends CustomPainter {
  _Hills(this.seed, this.color);
  final int seed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed + 2);
    final w = size.width, h = size.height;
    for (var layer = 0; layer < 2; layer++) {
      final base = h * (0.78 + layer * 0.08);
      final path = Path()..moveTo(0, h);
      final a = r.nextDouble() * math.pi * 2;
      for (var x = 0.0; x <= w; x += w / 24) {
        final y = base -
            h * 0.05 * math.sin(x / w * math.pi * (1.2 + layer) + a) -
            h * 0.02 * math.sin(x / w * math.pi * 5 + a * 2);
        path.lineTo(x, y);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = Color.lerp(color, Colors.black, 0.2 + layer * 0.3)!,
      );
    }
  }

  @override
  bool shouldRepaint(_Hills old) => old.seed != seed;
}

/// "2:13".
String durationText(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// The full player: cover, title, seek bar, controls, a nature sound to
/// add underneath, a sleep timer, and what plays next.
class NowPlayingPage extends ConsumerWidget {
  const NowPlayingPage({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const NowPlayingPage()),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(musicProvider);
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          final t = m.track;
          final width = MediaQuery.sizeOf(context).width;
          final cover = math.min(width - 72, 320.0);
          final fraction = m.duration.inMilliseconds == 0
              ? 0.0
              : (m.position.inMilliseconds / m.duration.inMilliseconds)
                    .clamp(0.0, 1.0);
          return Scaffold(
            appBar: AppBar(
              title: const Text('Now playing'),
              leading: IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                children: [
                  if (m.error case final e?) _ErrorBanner(e, m.clearError),
                  Center(
                    child: t != null
                        ? CoverArt(track: t, size: cover, radius: 28)
                        : SizedBox.square(
                            dimension: cover,
                            child: const Center(child: MoonImage(size: 180)),
                          ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    t?.title ?? _layerName(m.layer) ?? 'Nothing playing',
                    style: text.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t != null
                        ? '${t.mood.label} · ${t.about}'
                        : 'A nature sound, on a loop.',
                    style: TextStyle(color: c.muted, height: 1.45),
                  ),
                  if (t != null) ...[
                    const SizedBox(height: 14),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                        overlayShape: SliderComponentShape.noOverlay,
                        activeTrackColor: c.accent,
                        inactiveTrackColor: c.line,
                        thumbColor: c.text,
                      ),
                      child: Slider(
                        value: fraction,
                        semanticFormatterCallback: (_) =>
                            '${durationText(m.position)} of ${durationText(m.duration)}',
                        onChanged: (v) => m.seek(v),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(durationText(m.position),
                            style: TextStyle(color: c.faint, fontSize: 12)),
                        const Spacer(),
                        Text(durationText(m.duration),
                            style: TextStyle(color: c.faint, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          tooltip: 'Previous',
                          iconSize: 34,
                          onPressed: m.previous,
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                        Material(
                          color: c.button,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: m.toggle,
                            child: SizedBox.square(
                              dimension: 72,
                              child: Icon(
                                m.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                size: 38,
                                color: c.onButton,
                                semanticLabel: m.playing ? 'Pause' : 'Play',
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next',
                          iconSize: 34,
                          onPressed: m.next,
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 22),
                  _Label('Add a sound underneath'),
                  const SizedBox(height: 8),
                  LayerChips(value: m.layer, onChanged: m.setLayer),
                  if (m.layer != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.volume_down_rounded, color: c.faint, size: 20),
                        Expanded(
                          child: Slider(
                            value: m.layerVolume,
                            label: 'Sound volume',
                            onChanged: m.setLayerVolume,
                            activeColor: c.accent,
                            inactiveColor: c.line,
                          ),
                        ),
                        Icon(Icons.volume_up_rounded, color: c.faint, size: 20),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  _Label('Sleep timer'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, d) in const [
                        ('Off', null),
                        ('15 min', Duration(minutes: 15)),
                        ('30 min', Duration(minutes: 30)),
                        ('1 hour', Duration(hours: 1)),
                      ])
                        _Chip(
                          label: d != null &&
                                  m.sleepChoice == d &&
                                  m.sleepLeft != null
                              ? '${durationText(m.sleepLeft!)} left'
                              : label,
                          selected: m.sleepChoice == d,
                          onTap: () => m.setSleepTimer(d),
                        ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  _Label('All music'),
                  const SizedBox(height: 4),
                  for (final q in tracks)
                    TrackRow(
                      track: q,
                      current: q.id == t?.id,
                      onTap: () => m.play(q, from: tracks),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String? _layerName(String? id) => id == null ? null : layerById(id)?.name;
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message, this.onClose);
  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      decoration: BoxDecoration(
        color: c.surface2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          Icon(Icons.volume_off_rounded, color: c.muted, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: const TextStyle(fontSize: 13, height: 1.4))),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.3,
      color: MmColors.of(context).faint,
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.button : c.surface2,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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

/// None, or one of the nature sounds.
class LayerChips extends StatelessWidget {
  const LayerChips({super.key, required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Chip(label: 'None', selected: value == null, onTap: () => onChanged(null)),
        for (final l in natureLayers)
          _Chip(label: l.name, selected: value == l.id, onTap: () => onChanged(l.id)),
      ],
    );
  }
}

/// A track in a list: small cover, title, mood and length.
class TrackRow extends StatelessWidget {
  const TrackRow({super.key, required this.track, required this.onTap, this.current = false});
  final Track track;
  final VoidCallback onTap;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            CoverArt(track: track, size: 48, radius: 10),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: current ? c.accent : c.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${track.mood.label} · ${track.lengthLabel}',
                    style: TextStyle(color: c.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(
              current ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
              color: current ? c.accent : c.muted,
            ),
          ],
        ),
      ),
    );
  }
}

/// The small player above the dock, while something plays.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(musicProvider);
    if (!m.active) return const SizedBox.shrink();
    final c = MmColors.of(context);
    final t = m.track;
    final title = t?.title ?? layerById(m.layer ?? '')?.name ?? '';
    final sub = [
      if (t != null) t.mood.label,
      if (m.layer != null && t != null) '+ ${layerById(m.layer!)?.name}',
      if (m.sleepLeft != null) 'stops in ${durationText(m.sleepLeft!)}',
    ].join(' ');
    final fraction = m.duration.inMilliseconds == 0
        ? 0.0
        : (m.position.inMilliseconds / m.duration.inMilliseconds).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Material(
        color: c.surface,
        elevation: 6,
        shadowColor: Colors.black54,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => NowPlayingPage.open(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
                child: Row(
                  children: [
                    if (t != null)
                      CoverArt(track: t, size: 40, radius: 10)
                    else
                      const SizedBox.square(
                        dimension: 40,
                        child: Center(child: MoonImage(size: 30, glow: 0.3)),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: c.text,
                            ),
                          ),
                          if (sub.isNotEmpty)
                            Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: c.muted, fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                    if (t != null)
                      IconButton(
                        tooltip: m.playing ? 'Pause' : 'Play',
                        onPressed: m.toggle,
                        icon: Icon(m.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      ),
                    IconButton(
                      tooltip: 'Stop',
                      onPressed: m.stopAll,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              if (t != null)
                LinearProgressIndicator(
                  value: fraction,
                  minHeight: 2,
                  color: c.accent,
                  backgroundColor: c.line,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
