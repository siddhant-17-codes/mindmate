import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/moon_image.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_themed.dart';
import 'practice_widgets.dart';
import 'session_widgets.dart';
import 'audio.dart';

/// Gentle words to come back to while sitting, one every 40 seconds.
const quietPrompts = [
  'Let your shoulders drop.',
  'Notice the air coming in, and going out.',
  'If your mind wanders, that is fine. Come back to the moon.',
  'Feel where your body touches the chair or floor.',
  'Nothing to do. Nothing to fix. Just sit.',
  'Let the next thought pass like a cloud.',
];

/// Quiet minutes: sit with the moon. A bowl rings at the start and the
/// end; a calm sound can play in between.
class QuietPage extends ConsumerStatefulWidget {
  const QuietPage({super.key, required this.practice});

  final Practice practice;

  @override
  ConsumerState<QuietPage> createState() => _QuietPageState();
}

class _QuietPageState extends ConsumerState<QuietPage>
    with SingleTickerProviderStateMixin {
  int _minutes = 3;
  String? _sound = 'bowls';
  bool _running = false;
  bool _finishing = false;
  late final SoundPlayer _player;

  late final AnimationController _clock = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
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
    if (_running) _player.stop(fade: false);
    super.dispose();
  }

  void _start() {
    setState(() => _running = true);
    _player.chime();
    final s = _sound;
    if (s != null) _player.loop(s);
    _clock.duration = Duration(seconds: _total);
    _clock.forward(from: 0);
  }

  void _pause() => setState(() {
    _clock.isAnimating ? _clock.stop() : _clock.forward();
  });

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final seconds = _elapsed.round();
    _clock.stop();
    setState(() => _running = false);
    _player.stop();
    _player.chime();
    await finishPractice(context, ref, widget.practice.id, seconds: seconds);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          return Scaffold(
            appBar: AppBar(title: Text(widget.practice.name)),
            body: SafeArea(
              child: AnimatedBuilder(
                animation: _clock,
                builder: (context, _) {
                  final e = _elapsed;
                  // The glow rises and falls about every ten seconds.
                  final glow = _running
                      ? 0.5 + 0.5 * math.sin(e / 10 * 2 * math.pi)
                      : 0.4;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Center(
                            child: MoonImage(size: 260, glow: glow, turn: e / 600),
                          ),
                        ),
                        if (_running) ...[
                          Text(
                            quietPrompts[(e ~/ 40) % quietPrompts.length],
                            textAlign: TextAlign.center,
                            style: text.titleLarge?.copyWith(height: 1.4),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${clockText(_total - e.round())} left',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.muted),
                          ),
                          const SizedBox(height: 24),
                          SessionControls(
                            paused: !_clock.isAnimating,
                            onPause: _pause,
                            onFinish: _finish,
                          ),
                        ] else ...[
                          Text(
                            'Sit comfortably and watch the moon. When your '
                            'mind wanders, gently come back to it.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.muted, height: 1.5),
                          ),
                          const SizedBox(height: 20),
                          OptionRow<int>(
                            label: 'How long',
                            options: const [
                              (1, '1 min'),
                              (3, '3 min'),
                              (5, '5 min'),
                              (10, '10 min'),
                            ],
                            value: _minutes,
                            onChanged: (v) => setState(() => _minutes = v),
                          ),
                          const SizedBox(height: 16),
                          SoundOption(
                            value: _sound,
                            onChanged: (v) => setState(() => _sound = v),
                          ),
                          const SizedBox(height: 22),
                          MmButton.primary(label: 'Start', onPressed: _start),
                        ],
                      ],
                    ),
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
