import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_image.dart';
import 'audio.dart';
import 'practice_widgets.dart';
import 'session_widgets.dart';

/// The moon that breathes: it grows as you breathe in, rests on a hold and
/// shrinks as you breathe out, with the word and a count under it.
class BreathView extends StatelessWidget {
  const BreathView({
    super.key,
    required this.pattern,
    required this.steps,
    required this.elapsed,
    this.maxMoon = 300,
  });

  final String pattern;
  final List<BreathStep> steps;
  final double elapsed;
  final double maxMoon;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final still = MediaQuery.of(context).disableAnimations;
    final (step, progress) = breathAt(steps, elapsed);
    final s = steps[step];
    final lungs = lungsAt(steps, elapsed);
    final left = (s.seconds * (1 - progress)).ceil();
    final small = maxMoon * 0.5;
    return Column(
      children: [
        Expanded(
          child: Center(
            // Drawn once at full size and scaled, so it stays sharp and
            // never reloads while it breathes.
            child: Transform.scale(
              scale: still ? 0.8 : (small + (maxMoon - small) * lungs) / maxMoon,
              child: MoonImage(
                size: maxMoon,
                glow: 0.25 + 0.75 * lungs,
                turn: elapsed / 600,
              ),
            ),
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            breathLabel(s.move, pattern),
            textAlign: TextAlign.center,
            style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$left',
          style: TextStyle(
            fontSize: 40,
            height: 1.1,
            fontWeight: FontWeight.w300,
            color: c.muted,
          ),
        ),
      ],
    );
  }
}

/// Plays a soft tone and a light buzz each time the breath changes, so it
/// can be followed with eyes closed.
class BreathCues {
  BreathCues(this.sound);
  final SoundPlayer sound;
  int _last = -1;
  bool tones = true;

  void reset() => _last = -1;

  void at(List<BreathStep> steps, double elapsed) {
    final (step, _) = breathAt(steps, elapsed);
    if (step == _last) return;
    _last = step;
    HapticFeedback.lightImpact();
    if (!tones) return;
    switch (steps[step].move) {
      case BreathMove.inhale || BreathMove.topUp:
        sound.cue(inhale: true);
      case BreathMove.exhale:
        sound.cue(inhale: false);
      case BreathMove.hold:
        break;
    }
  }
}

/// Guided breathing. It starts at once with three seconds to get ready;
/// how long, an easier pace and the tones can be changed while it runs.
class BreathingPage extends ConsumerStatefulWidget {
  const BreathingPage({super.key, required this.practice});

  final Practice practice;

  @override
  ConsumerState<BreathingPage> createState() => _BreathingPageState();
}

class _BreathingPageState extends ConsumerState<BreathingPage>
    with SingleTickerProviderStateMixin {
  late final String _pattern = widget.practice.pattern ?? 'calm_sigh';
  late int _minutes = widget.practice.minutes.clamp(1, 5);
  bool _easy = false;
  bool _finishing = false;
  late final SoundPlayer _sound;
  late final BreathCues _cues;

  /// Counts the whole session in seconds, with 3 seconds to get ready.
  late final AnimationController _clock = AnimationController(
    vsync: this,
    upperBound: 3600,
  )..addListener(_tick);

  static const _ready = 3.0;

  BreathPattern get _p => breathPattern(_pattern);
  List<BreathStep> get _steps => _p.stepsFor(easy: _easy);
  double get _total => _minutes * 60.0;
  double get _breathing => (_clock.value - _ready).clamp(0, _total);

  @override
  void initState() {
    super.initState();
    _sound = ref.read(soundPlayerProvider);
    _cues = BreathCues(_sound);
    _run();
  }

  void _run() {
    final left = (_total + _ready) - _clock.value;
    _clock.animateTo(
      _total + _ready,
      duration: Duration(milliseconds: (left * 1000).round()),
    );
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _tick() {
    if (_clock.value >= _ready) _cues.at(_steps, _breathing);
    if (_clock.value >= _total + _ready && !_finishing) _finish();
  }

  void _pause() => setState(() {
    if (_clock.isAnimating) {
      _clock.stop();
    } else {
      _run();
    }
  });

  void _setMinutes(int m) {
    setState(() => _minutes = m);
    if (_clock.isAnimating) _run();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final seconds = _breathing.round();
    _clock.stop();
    _sound.chime();
    await finishPractice(context, ref, widget.practice.id, seconds: seconds);
    if (mounted) Navigator.of(context).pop(true);
  }

  void _why() {
    final p = _p;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => MmThemed(
        child: InfoSheet(
          title: 'Why ${p.name.toLowerCase()} works',
          body: p.why,
          source: p.source,
          note: breathCaution,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final p = _p;
          return Scaffold(
            appBar: AppBar(
              title: Text(p.name),
              actions: [
                TextButton(onPressed: _why, child: const Text('Why?')),
              ],
            ),
            body: SafeArea(
              child: AnimatedBuilder(
                animation: _clock,
                builder: (context, _) {
                  final ready = _clock.value < _ready;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Column(
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final m in const [1, 3, 5])
                              SmallChip(
                                label: '$m min',
                                selected: _minutes == m,
                                onTap: () => _setMinutes(m),
                              ),
                            SmallChip(
                              label: 'Easier pace',
                              selected: _easy,
                              onTap: () => setState(() => _easy = !_easy),
                            ),
                            SmallChip(
                              label: 'Tones',
                              icon: _cues.tones
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              selected: _cues.tones,
                              onTap: () =>
                                  setState(() => _cues.tones = !_cues.tones),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: _breathing / _total,
                          minHeight: 3,
                          color: c.ring,
                          backgroundColor: c.line,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${clockText((_total - _breathing).round())} left · '
                          '${p.perMinute(easy: _easy)} breaths a minute',
                          style: TextStyle(color: c.muted, fontSize: 13),
                        ),
                        Expanded(
                          child: ready
                              ? _GetReady(
                                  seconds: (_ready - _clock.value).ceil(),
                                  line: p.howTo,
                                )
                              : BreathView(
                                  pattern: _pattern,
                                  steps: _steps,
                                  elapsed: _breathing,
                                ),
                        ),
                        const SizedBox(height: 20),
                        SessionControls(
                          paused: !_clock.isAnimating,
                          onPause: _pause,
                          onFinish: _finish,
                        ),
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

class _GetReady extends StatelessWidget {
  const _GetReady({required this.seconds, required this.line});
  final int seconds;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const MoonImage(size: 150, glow: 0.3),
        const SizedBox(height: 28),
        Text(
          'Get ready… $seconds',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        Text(
          line,
          textAlign: TextAlign.center,
          style: TextStyle(color: c.muted, height: 1.5),
        ),
      ],
    );
  }
}
