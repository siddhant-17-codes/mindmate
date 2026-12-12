import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/lunar_moon.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import 'practice_widgets.dart';
import 'session_widgets.dart';
import 'sound_player.dart';

/// Guided breathing: pick a pattern, a pace and how long, read why it
/// works, then follow the moon. It grows as you breathe in, rests on a
/// hold and shrinks as you breathe out.
class BreathingPage extends ConsumerStatefulWidget {
  const BreathingPage({super.key, required this.practice});

  final Practice practice;

  @override
  ConsumerState<BreathingPage> createState() => _BreathingPageState();
}

class _BreathingPageState extends ConsumerState<BreathingPage>
    with SingleTickerProviderStateMixin {
  late String _pattern = widget.practice.pattern ?? 'calm_sigh';
  late int _minutes = widget.practice.minutes;
  bool _easy = false;
  String? _sound;
  bool _running = false;
  int _lastStep = -1;
  late final SoundPlayer _player;

  late final AnimationController _clock = AnimationController(vsync: this)
    ..addListener(_tick)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });

  BreathPattern get _p => breathPattern(_pattern);
  List<BreathStep> get _steps => _p.stepsFor(easy: _easy);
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

  void _tick() {
    final (step, _) = breathAt(_steps, _elapsed);
    if (step != _lastStep) {
      _lastStep = step;
      HapticFeedback.selectionClick();
    }
  }

  void _start() {
    setState(() => _running = true);
    _lastStep = -1;
    _clock.duration = Duration(seconds: _total);
    _clock.forward(from: 0);
    final s = _sound;
    if (s != null) _player.loop(s);
  }

  void _pause() {
    setState(() {
      if (_clock.isAnimating) {
        _clock.stop();
      } else {
        _clock.forward();
      }
    });
  }

  bool _finishing = false;

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final seconds = _elapsed.round();
    _clock.stop();
    setState(() => _running = false);
    _player.stop();
    _player.chime();
    final practice = practiceById(_pattern) ?? widget.practice;
    await finishPractice(context, ref, practice, seconds: seconds);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(_running ? _p.name : 'Breathe')),
          body: SafeArea(child: _running ? _session(context) : _setup(context)),
        ),
      ),
    );
  }

  Widget _setup(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final p = _p;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: LunarMoon(size: 150, glow: 0.4)),
        const SizedBox(height: 4),
        OptionRow<String>(
          label: 'Pattern',
          options: [for (final b in breathPatterns) (b.id, b.name)],
          value: _pattern,
          onChanged: (v) => setState(() => _pattern = v),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: Text(p.name, style: text.headlineSmall)),
            if (p.harder) const Tag('Harder'),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${_paceSummary(p)} · ${p.perMinute(easy: _easy)} breaths a minute',
          style: TextStyle(color: c.muted),
        ),
        const SizedBox(height: 18),
        OptionRow<bool>(
          label: 'Pace',
          options: const [(false, 'Normal'), (true, 'Easier')],
          value: _easy,
          onChanged: (v) => setState(() => _easy = v),
        ),
        const SizedBox(height: 18),
        OptionRow<int>(
          label: 'How long',
          options: const [(2, '2 min'), (3, '3 min'), (5, '5 min')],
          value: _minutes,
          onChanged: (v) => setState(() => _minutes = v),
        ),
        const SizedBox(height: 18),
        SoundOption(value: _sound, onChanged: (v) => setState(() => _sound = v)),
        const SizedBox(height: 22),
        MmCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.lightbulb_outline, size: 18, color: c.accent),
                  const SizedBox(width: 8),
                  const Text(
                    'Why this works',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(p.why, style: const TextStyle(height: 1.55)),
              if (p.source != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Source: ${p.source}',
                  style: TextStyle(fontSize: 12, color: c.faint),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          breathCaution,
          style: TextStyle(fontSize: 12, color: c.faint, height: 1.5),
        ),
        const SizedBox(height: 20),
        MmButton.primary(label: 'Start', onPressed: _start),
      ],
      ),
    );
  }

  String _paceSummary(BreathPattern p) {
    String n(double s) => s == s.roundToDouble() ? '${s.round()}' : '$s';
    final steps = p.stepsFor(easy: _easy);
    return steps
        .map(
          (s) =>
              '${n(s.seconds)} ${switch (s.move) {
                BreathMove.inhale => 'in',
                BreathMove.topUp => 'more',
                BreathMove.hold => 'hold',
                BreathMove.exhale => 'out',
              }}',
        )
        .join(' · ');
  }

  Widget _session(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final still = MediaQuery.of(context).disableAnimations;
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        final e = _elapsed;
        final (step, progress) = breathAt(_steps, e);
        final s = _steps[step];
        final lungs = lungsAt(_steps, e);
        final secondsLeft = (s.seconds * (1 - progress)).ceil();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: _clock.value,
                minHeight: 3,
                color: c.ring,
                backgroundColor: c.line,
                borderRadius: BorderRadius.circular(2),
              ),
              const SizedBox(height: 8),
              Text(
                '${clockText(_total - e.round())} left',
                style: TextStyle(color: c.muted, fontSize: 13),
              ),
              Expanded(
                child: Center(
                  child: LunarMoon(
                    size: still ? 240 : 170 + 120 * lungs,
                    glow: lungs,
                  ),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  breathLabel(s.move, _pattern),
                  textAlign: TextAlign.center,
                  style: text.headlineMedium,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$secondsLeft',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: c.muted,
                ),
              ),
              const SizedBox(height: 22),
              SessionControls(
                paused: !_clock.isAnimating,
                onPause: _pause,
                onFinish: _finish,
              ),
            ],
          ),
        );
      },
    );
  }
}
