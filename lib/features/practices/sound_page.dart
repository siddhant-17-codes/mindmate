import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/lunar_moon.dart';
import '../../ui/mm_themed.dart';
import 'practice_data.dart';
import 'practice_widgets.dart';
import 'session_widgets.dart';
import 'sound_player.dart';

/// Listen: one of MindMate's own sounds on a loop, with a sleep timer.
/// Switch sounds without leaving. When the timer ends the sound fades out
/// and the session is saved quietly (you may be asleep); stopping it
/// yourself asks how you feel.
class SoundPage extends ConsumerStatefulWidget {
  const SoundPage({super.key, required this.practice});

  final Practice practice;

  @override
  ConsumerState<SoundPage> createState() => _SoundPageState();
}

class _SoundPageState extends ConsumerState<SoundPage>
    with SingleTickerProviderStateMixin {
  late Practice _p = widget.practice;
  int _minutes = 20;
  bool _playing = false;
  bool _done = false;
  late final SoundPlayer _player;

  late final AnimationController _clock = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _timerEnded();
    });

  int get _total => _minutes * 60;
  double get _elapsed => _clock.value * _total;

  @override
  void initState() {
    super.initState();
    _player = ref.read(soundPlayerProvider);
    _clock.value; // Create the clock now, never first in dispose().
  }

  @override
  void dispose() {
    _clock.dispose();
    if (_playing) _player.stop(fade: false);
    super.dispose();
  }

  void _play() {
    setState(() => _playing = true);
    _player.loop(_p.sound!);
    _clock.duration = Duration(seconds: _total);
    _clock.forward(from: _clock.value >= 1 ? 0 : _clock.value);
  }

  void _switchTo(Practice p) {
    setState(() => _p = p);
    if (_playing) _player.loop(p.sound!);
  }

  Future<void> _timerEnded() async {
    if (_done) return;
    _done = true;
    setState(() => _playing = false);
    await _player.stop();
    try {
      await ref
          .read(sessionStoreProvider)
          .add(_p.id, seconds: _total, moodBefore: await todaysMood(ref));
    } catch (_) {}
  }

  Future<void> _stop() async {
    if (_done) return;
    _done = true;
    final seconds = _elapsed.round();
    _clock.stop();
    setState(() => _playing = false);
    _player.stop();
    if (seconds < 60) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await finishPractice(context, ref, _p, seconds: seconds);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          final others = practicesIn(PracticeSection.listen);
          return Scaffold(
            appBar: AppBar(title: const Text('Listen')),
            body: SafeArea(
              child: AnimatedBuilder(
                animation: _clock,
                builder: (context, _) {
                  final e = _elapsed;
                  final glow = _playing
                      ? 0.5 + 0.5 * math.sin(e / 12 * 2 * math.pi)
                      : 0.3;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Center(child: LunarMoon(size: 240, glow: glow)),
                      ),
                      Text(
                        _p.name,
                        textAlign: TextAlign.center,
                        style: text.headlineMedium,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(32, 6, 32, 0),
                        child: Text(
                          _p.description,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: c.muted, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Center(
                        child: Material(
                          color: c.button,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _playing ? _stop : (_done ? null : _play),
                            child: SizedBox.square(
                              dimension: 72,
                              child: Icon(
                                _playing
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded,
                                size: 36,
                                color: c.onButton,
                                semanticLabel: _playing ? 'Stop' : 'Play',
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _playing
                            ? 'Stops in ${clockText(_total - e.round())}'
                            : (_done ? 'Sleep well.' : 'Fades out after the timer'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      if (!_playing && !_done)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: OptionRow<int>(
                            label: 'Timer',
                            options: const [
                              (10, '10 min'),
                              (20, '20 min'),
                              (30, '30 min'),
                              (60, '1 hour'),
                            ],
                            value: _minutes,
                            onChanged: (v) => setState(() => _minutes = v),
                          ),
                        ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 92,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            for (final o in others)
                              _SoundChip(
                                practice: o,
                                selected: o.id == _p.id,
                                onTap: _done ? null : () => _switchTo(o),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SoundChip extends StatelessWidget {
  const _SoundChip({
    required this.practice,
    required this.selected,
    required this.onTap,
  });

  final Practice practice;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Semantics(
        button: true,
        selected: selected,
        label: practice.name,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: SizedBox(
            width: 72,
            child: Column(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected ? c.accent : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: PracticeArt(practice: practice, size: 52),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  practice.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? c.text : c.muted,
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
