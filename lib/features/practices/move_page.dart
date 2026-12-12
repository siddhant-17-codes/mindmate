import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import 'pose_image.dart';
import 'practice_widgets.dart';
import 'session_widgets.dart';
import 'audio.dart';

/// One timed part of a yoga session: a pose, or one side of it.
class MoveSegment {
  const MoveSegment(this.pose, this.seconds, {this.side});
  final Practice pose;
  final int seconds;

  /// "Right side" / "Left side" for poses done on both sides.
  final String? side;

  bool get mirrored => side == 'Left side';
}

/// The timed parts of a pose or a flow, both sides split in two.
List<MoveSegment> segmentsFor(Practice p) {
  final steps = p.kind == PracticeKind.flow
      ? p.flow
      : [FlowStep(p.id, p.seconds)];
  return [
    for (final s in steps)
      if (practiceById(s.pose) case final pose?)
        if (pose.bothSides) ...[
          MoveSegment(pose, s.seconds ~/ 2, side: 'Right side'),
          MoveSegment(pose, s.seconds - s.seconds ~/ 2, side: 'Left side'),
        ] else
          MoveSegment(pose, s.seconds),
  ];
}

/// A yoga pose or flow. First what it is (figure, steps, why it may help);
/// then it plays like a session: the pose, a ring counting down, a chime
/// at each change, "switch sides" when needed, and what comes next.
class MovePage extends ConsumerStatefulWidget {
  const MovePage({super.key, required this.practice});

  final Practice practice;

  @override
  ConsumerState<MovePage> createState() => _MovePageState();
}

class _MovePageState extends ConsumerState<MovePage>
    with SingleTickerProviderStateMixin {
  late final List<MoveSegment> _segments = segmentsFor(widget.practice);
  late final int _total = _segments.fold(0, (a, s) => a + s.seconds);
  String? _sound = 'drone';
  bool _running = false;
  bool _finishing = false;
  int _lastSegment = 0;
  late final SoundPlayer _player;

  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: Duration(seconds: _total),
  )
    ..addListener(_tick)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });

  double get _elapsed => _clock.value * _total;

  /// The segment at [elapsed], and seconds into it.
  (int, double) _at(double elapsed) {
    var t = elapsed;
    for (var i = 0; i < _segments.length; i++) {
      if (t < _segments[i].seconds) return (i, t);
      t -= _segments[i].seconds;
    }
    return (_segments.length - 1, _segments.last.seconds.toDouble());
  }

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
    final (i, _) = _at(_elapsed);
    if (i != _lastSegment) {
      _lastSegment = i;
      _player.chime();
    }
  }

  void _start() {
    setState(() => _running = true);
    _lastSegment = 0;
    _player.chime();
    final s = _sound;
    if (s != null) _player.loop(s);
    _clock.forward(from: 0);
  }

  void _pause() => setState(() {
    _clock.isAnimating ? _clock.stop() : _clock.forward();
  });

  void _next() {
    final (i, _) = _at(_elapsed);
    if (i >= _segments.length - 1) {
      _finish();
      return;
    }
    final start = _segments.take(i + 1).fold(0, (a, s) => a + s.seconds);
    final wasRunning = _clock.isAnimating;
    _clock.value = start / _total;
    if (wasRunning) _clock.forward();
  }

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
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(_running ? widget.practice.name : ''),
            backgroundColor: Colors.transparent,
          ),
          extendBodyBehindAppBar: !_running,
          body: _running
              ? SafeArea(child: _session(context))
              : _setup(context),
        ),
      ),
    );
  }

  Widget _setup(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final p = widget.practice;
    final flow = p.kind == PracticeKind.flow;
    Widget heading(String s) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Text(
        s,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    );
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: EdgeInsets.fromLTRB(
                  40,
                  MediaQuery.paddingOf(context).top + 56,
                  40,
                  20,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [c.skyTop, c.ground],
                  ),
                ),
                child: Center(
                  child: PoseImage(
                    pose: flow ? p.flow.first.pose : p.id,
                    size: 260,
                    playing: !_finishing,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(p.name, style: text.headlineMedium),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (p.otherName != null) Tag(p.otherName!),
                        Tag(p.durationLabel),
                        if (flow) Tag('${p.flow.length} poses'),
                        if (p.bothSides) const Tag('Both sides'),
                        for (final g in p.goals) Tag(g.label),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      p.description,
                      style: TextStyle(color: c.muted, height: 1.5),
                    ),
                    if (flow) ...[
                      heading('The flow'),
                      MmCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < p.flow.length; i++)
                              _FlowRow(step: p.flow[i], first: i == 0),
                          ],
                        ),
                      ),
                    ] else ...[
                      heading('How to do it'),
                      for (var i = 0; i < p.steps.length; i++)
                        _NumberedStep(n: i + 1, text: p.steps[i]),
                      heading('Why it may help'),
                      for (final b in p.benefits)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.check_circle_outline,
                                  size: 18,
                                  color: c.accent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(b)),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 20),
                    SoundOption(
                      value: _sound,
                      onChanged: (v) => setState(() => _sound = v),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.surface2,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, size: 18, color: c.muted),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              yogaCaution,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.muted,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: MmButton.primary(
              label: flow ? 'Start flow' : 'Start · ${p.durationLabel}',
              onPressed: _start,
            ),
          ),
        ),
      ],
    );
  }

  Widget _session(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        final (i, into) = _at(_elapsed);
        final seg = _segments[i];
        final next = i + 1 < _segments.length ? _segments[i + 1] : null;
        final left = (seg.seconds - into).ceil();
        final switching = next != null &&
            next.pose.id == seg.pose.id &&
            next.side != null;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            children: [
              Row(
                children: [
                  for (var k = 0; k < _segments.length; k++)
                    Expanded(
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: k <= i ? c.ring : c.line,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, box) => PoseImage(
                      pose: seg.pose.id,
                      size: (box.maxWidth < box.maxHeight
                              ? box.maxWidth
                              : box.maxHeight)
                          .clamp(120.0, 320.0),
                      mirrored: seg.mirrored,
                      playing: _clock.isAnimating,
                    ),
                  ),
                ),
              ),
              Text(seg.pose.name, style: text.headlineMedium),
              if (seg.pose.steps.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    seg.pose.steps[(into ~/ 10) % seg.pose.steps.length],
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.muted, height: 1.45),
                  ),
                ),
              if (seg.side != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    seg.side!,
                    style: TextStyle(
                      color: c.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              CountdownRing(
                progress: into / seg.seconds,
                size: 96,
                child: Semantics(
                  label: '$left seconds left',
                  excludeSemantics: true,
                  child: Text(
                    '$left',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                next == null
                    ? 'Last pose. Breathe slowly.'
                    : switching
                    ? 'Next: switch sides'
                    : 'Next: ${next.pose.name}',
                style: TextStyle(color: c.muted),
              ),
              const SizedBox(height: 20),
              SessionControls(
                paused: !_clock.isAnimating,
                onPause: _pause,
                onFinish: _finish,
                onSkip: _next,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NumberedStep extends StatelessWidget {
  const _NumberedStep({required this.n, required this.text});

  final int n;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.surface2, shape: BoxShape.circle),
            child: Text(
              '$n',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(text, style: const TextStyle(height: 1.45)),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowRow extends StatelessWidget {
  const _FlowRow({required this.step, required this.first});

  final FlowStep step;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final pose = practiceById(step.pose)!;
    return Container(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: c.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          PracticeArt(practice: pose, size: 48, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pose.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (pose.bothSides)
                  Text(
                    'Both sides',
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
              ],
            ),
          ),
          Text(
            step.seconds < 60
                ? '${step.seconds} sec'
                : clockText(step.seconds),
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
