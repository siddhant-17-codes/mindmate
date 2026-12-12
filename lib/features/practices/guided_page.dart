import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_phase.dart';
import 'practice_widgets.dart';

/// Breathing phases, four seconds each.
const breathPhases = ['Breathe in', 'Hold', 'Breathe out'];
const breathSeconds = 4;

/// Rounds of in, hold, out: 6 rounds take about 72 seconds.
const breathRounds = 6;

/// Guided breathing (the moon grows as you breathe in) or quiet minutes
/// (a timer with a still moon). Asks how you feel before and after.
class GuidedPage extends ConsumerStatefulWidget {
  const GuidedPage({super.key, required this.practice});

  final Practice practice;

  @override
  ConsumerState<GuidedPage> createState() => _GuidedPageState();
}

class _GuidedPageState extends ConsumerState<GuidedPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _moon = AnimationController(
    vsync: this,
    duration: const Duration(seconds: breathSeconds),
  );
  Timer? _timer;
  int? _before;
  bool _running = false;
  int _elapsed = 0;
  int _quietMinutes = 3;

  bool get _breathing => widget.practice.kind == PracticeKind.breathing;

  int get _total =>
      _breathing ? breathRounds * 3 * breathSeconds : _quietMinutes * 60;

  @override
  void dispose() {
    _timer?.cancel();
    _moon.dispose();
    super.dispose();
  }

  void _start() {
    setState(() {
      _running = true;
      _elapsed = 0;
    });
    _syncMoon();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsed++);
      if (_elapsed >= _total) {
        _finish();
      } else if (_elapsed % breathSeconds == 0) {
        _syncMoon();
      }
    });
  }

  /// In: grow; hold: stay; out: shrink. Still when animations are off.
  void _syncMoon() {
    if (!_breathing || MediaQuery.of(context).disableAnimations) return;
    final phase = (_elapsed ~/ breathSeconds) % 3;
    if (phase == 0) _moon.forward(from: 0);
    if (phase == 2) _moon.reverse(from: 1);
  }

  Future<void> _finish() async {
    _timer?.cancel();
    _moon.stop();
    final seconds = _elapsed;
    setState(() => _running = false);
    await finishPractice(
      context,
      ref,
      widget.practice,
      moodBefore: _before,
      seconds: seconds,
    );
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.practice;
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          final left = _total - _elapsed;
          final phase = breathPhases[(_elapsed ~/ breathSeconds) % 3];
          return Scaffold(
            appBar: AppBar(title: Text(p.name)),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _moon,
                          builder: (context, _) => MoonPhase(
                            level: 5,
                            size: 120 + 80 * _moon.value,
                          ),
                        ),
                      ),
                    ),
                    if (_running) ...[
                      Text(
                        _breathing ? phase : 'Just notice your breath',
                        textAlign: TextAlign.center,
                        style: text.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')} left',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.muted),
                      ),
                      const SizedBox(height: 24),
                      MmButton.secondary(label: 'Finish now', onPressed: _finish),
                    ] else ...[
                      Text(
                        p.description,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.muted, height: 1.5),
                      ),
                      if (!_breathing) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final m in [1, 3, 5])
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: ChoiceChip(
                                  label: Text('$m min'),
                                  selected: _quietMinutes == m,
                                  onSelected: (_) =>
                                      setState(() => _quietMinutes = m),
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      Text(
                        'Before you start, how do you feel?',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      MoodPick(
                        value: _before,
                        onChanged: (m) => setState(() => _before = m),
                      ),
                      const SizedBox(height: 20),
                      MmButton.primary(label: 'Start', onPressed: _start),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
