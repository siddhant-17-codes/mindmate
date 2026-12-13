import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../services/firebase/journal_service.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_image.dart';
import '../../widgets/help_card.dart';
import 'audio.dart';
import 'breathing_page.dart';
import 'pose_image.dart';
import 'practice_widgets.dart';
import 'session_widgets.dart';

/// The id of the signed-in account, as it changes. Null when signed out.
final authUidProvider = StreamProvider<String?>(
  (ref) => FirebaseAuth.instance.authStateChanges().map((user) => user?.uid),
);

/// The signed-in person's journal; null when signed out. It follows the
/// account: another sign-in gets its own journal, never the previous one.
final journalBookProvider = Provider<JournalBook?>((ref) {
  final uid = ref.watch(authUidProvider.select((v) => v.valueOrNull));
  return journalForUid(uid ?? FirebaseAuth.instance.currentUser?.uid);
});

/// A moment ("Can't sleep"): a short intro with one Begin button, then one
/// continuous session through its steps with music underneath. "Panic
/// rising" skips the intro and starts at once, with help one tap away.
class MomentPage extends ConsumerStatefulWidget {
  const MomentPage({super.key, required this.moment});

  final Moment moment;

  @override
  ConsumerState<MomentPage> createState() => _MomentPageState();
}

class _MomentPageState extends ConsumerState<MomentPage>
    with SingleTickerProviderStateMixin {
  Moment get m => widget.moment;
  late bool _started = m.urgent;
  bool _finishing = false;
  int _lastStep = -1;
  final _writing = <int, TextEditingController>{};
  late final MusicController _music;
  late final BreathCues _cues;

  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: Duration(seconds: m.seconds),
  )
    ..addListener(_tick)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });

  double get _elapsed => _clock.value * m.seconds;

  /// The step at [elapsed], and seconds into it.
  (int, double) _at(double elapsed) {
    var t = elapsed;
    for (var i = 0; i < m.steps.length; i++) {
      if (t < m.steps[i].seconds) return (i, t);
      t -= m.steps[i].seconds;
    }
    return (m.steps.length - 1, m.steps.last.seconds.toDouble());
  }

  @override
  void initState() {
    super.initState();
    _music = ref.read(musicProvider);
    _cues = BreathCues(_music);
    _clock.value; // Create the clock now, never first in dispose().
    if (_started) WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  @override
  void dispose() {
    _clock.dispose();
    for (final c in _writing.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _begin() {
    setState(() => _started = true);
    _music.chime();
    if (m.track case final id?) {
      final t = trackById(id);
      if (t != null && _music.track?.id != id) _music.play(t, from: tracks);
    }
    if (m.layer case final l?) _music.setLayer(l);
    _clock.forward(from: 0);
  }

  void _tick() {
    final (i, into) = _at(_elapsed);
    if (i != _lastStep) {
      if (_lastStep >= 0) {
        _saveWriting(_lastStep);
        _music.chime();
      }
      _lastStep = i;
      _cues.reset();
      // Writing has no clock: it waits until the person is done. (Stopped
      // just after this tick, so it also holds when the session starts on
      // a writing step.)
      if (m.steps[i].kind == MomentStepKind.write) {
        Future.microtask(() {
          if (mounted) setState(_clock.stop);
        });
      }
      setState(() {});
    }
    final s = m.steps[i];
    if (s.kind == MomentStepKind.breathe) {
      // Breathing cues, but quieter than a full breathing session: no tone
      // while music plays, just the buzz.
      _cues.tones = _music.track == null;
      _cues.at(breathPattern(s.pattern!).steps, into);
    }
  }

  void _pause() => setState(() {
    _clock.isAnimating ? _clock.stop() : _clock.forward();
  });

  void _next() {
    final (i, _) = _at(_elapsed);
    if (i >= m.steps.length - 1) {
      _finish();
      return;
    }
    final start = m.steps.take(i + 1).fold(0, (a, s) => a + s.seconds);
    final wasRunning = _clock.isAnimating;
    _clock.value = start / m.seconds;
    if (wasRunning) _clock.forward();
  }

  /// Done writing: save it and go on with the clock running.
  void _doneWriting() {
    final (i, _) = _at(_elapsed);
    if (i >= m.steps.length - 1) {
      _finish();
      return;
    }
    _next();
    _clock.forward();
  }

  Future<void> _saveWriting(int step) async {
    final text = _writing[step]?.text.trim() ?? '';
    if (text.isEmpty) return;
    _writing[step]?.clear();
    final book = ref.read(journalBookProvider);
    if (book == null) return;
    final saved = await book.save(text);
    if (saved.risk != RiskLevel.none && mounted) _showHelp();
  }

  void _showHelp() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => MmThemed(
        child: Builder(
          builder: (context) => DecoratedBox(
            decoration: BoxDecoration(
              color: MmColors.of(context).surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: const SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 16),
                child: HelpCard(
                  message:
                      'If it feels like too much, you can talk to someone '
                      'right now.',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final seconds = _elapsed.round();
    _clock.stop();
    final (i, _) = _at(_elapsed);
    await _saveWriting(i);
    _music.chime();
    // Sleep: the music plays on and fades by itself. Focus: it keeps you
    // company while you work. Otherwise it fades out with the session.
    if (m.id == 'cant_sleep') {
      _music.setSleepTimer(const Duration(minutes: 20));
    } else if (m.id != 'cant_focus') {
      _music.fadeOutAll();
    }
    if (!mounted) return;
    await finishPractice(context, ref, m.sessionId, seconds: seconds);
    if (mounted) Navigator.of(context).pop(true);
  }

  void _why() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => MmThemed(
        child: InfoSheet(
          title: 'Why this helps',
          body: m.why,
          source: m.source,
          note: m.steps.any((s) => s.kind == MomentStepKind.move)
              ? yogaCaution
              : breathCaution,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(m.title),
            actions: [TextButton(onPressed: _why, child: const Text('Why?'))],
          ),
          body: SafeArea(
            child: _started ? _session(context) : _intro(context),
          ),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final track = m.track == null ? null : trackById(m.track!);
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
      children: [
        Text(m.intro, style: text.titleLarge?.copyWith(height: 1.35)),
        const SizedBox(height: 22),
        for (final (i, s) in m.steps.indexed)
          _OutlineRow(
            number: i + 1,
            title: s.title,
            detail: _detail(s),
            last: i == m.steps.length - 1,
          ),
        const SizedBox(height: 10),
        if (track != null || m.layer != null)
          Row(
            children: [
              Icon(Icons.music_note_rounded, size: 18, color: c.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${[
                    if (track != null) track.title,
                    if (m.layer case final l?) layerById(l)!.name,
                  ].join(' with ')} plays underneath.',
                  style: TextStyle(color: c.muted),
                ),
              ),
            ],
          ),
        const SizedBox(height: 26),
        MmButton.primary(
          label: 'Begin · ${m.durationLabel}',
          onPressed: _begin,
        ),
      ],
    );
  }

  String _detail(MomentStep s) {
    final time = s.seconds < 60 ? '${s.seconds} sec' : '${(s.seconds / 60).round()} min';
    final what = switch (s.kind) {
      MomentStepKind.breathe => breathPattern(s.pattern!).name,
      MomentStepKind.move => practiceById(s.pose!)!.name,
      MomentStepKind.ground => 'Your five senses',
      MomentStepKind.write => 'Writing, only you see it',
      MomentStepKind.rest => 'Stillness',
    };
    return '$what · $time';
  }

  Widget _session(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        final e = _elapsed;
        final (i, into) = _at(e);
        final s = m.steps[i];
        final left = (s.seconds - into).ceil();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Segments(
                steps: m.steps,
                current: i,
                progress: into / s.seconds,
              ),
              const SizedBox(height: 12),
              Text(
                'STEP ${i + 1} OF ${m.steps.length} · '
                '${s.kind == MomentStepKind.write ? 'TAKE YOUR TIME' : clockText(left)}',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w800,
                  color: c.faint,
                ),
              ),
              const SizedBox(height: 6),
              Text(s.title, style: text.headlineSmall),
              Expanded(child: _stepBody(context, s, into, i)),
              if (m.urgent) ...[
                Center(
                  child: TextButton.icon(
                    onPressed: _showHelp,
                    icon: const Icon(Icons.support_outlined, size: 18),
                    label: const Text('Feel unsafe? Talk to someone now'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFFFC857),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              if (s.kind == MomentStepKind.write)
                MmButton.primary(
                  label: i == m.steps.length - 1 ? 'Done' : 'Done, next step',
                  onPressed: _doneWriting,
                )
              else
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

  Widget _stepBody(BuildContext context, MomentStep s, double into, int i) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final lines = s.lines;
    String lineAt() => lines.isEmpty
        ? ''
        : lines[math.min(lines.length - 1, (into / s.seconds * lines.length).floor())];
    switch (s.kind) {
      case MomentStepKind.breathe:
        final p = breathPattern(s.pattern!);
        return BreathView(
          pattern: p.id,
          steps: p.steps,
          elapsed: into,
          maxMoon: 260,
        );
      case MomentStepKind.move:
        final pose = practiceById(s.pose!)!;
        final how = pose.steps;
        final line = how.isEmpty
            ? pose.description
            : how[(into ~/ 12) % how.length];
        return Column(
          children: [
            Expanded(
              child: Center(
                child: LayoutBuilder(
                  builder: (context, box) => PoseImage(
                    pose: pose.id,
                    size: math.min(box.maxWidth, box.maxHeight).clamp(120, 320),
                    playing: _clock.isAnimating,
                    mirrored: pose.bothSides && into > s.seconds / 2,
                  ),
                ),
              ),
            ),
            if (pose.bothSides)
              Text(
                into > s.seconds / 2 ? 'Left side' : 'Right side',
                style: TextStyle(color: c.accent, fontWeight: FontWeight.w700),
              ),
            const SizedBox(height: 6),
            Text(
              line,
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(height: 1.45),
            ),
          ],
        );
      case MomentStepKind.ground:
        final k = math.min(lines.length - 1, (into / s.seconds * lines.length).floor());
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${lines.length - k}',
              style: TextStyle(
                fontSize: 96,
                fontWeight: FontWeight.w200,
                color: c.moonLit,
                height: 1,
              ),
            ),
            const SizedBox(height: 18),
            Semantics(
              liveRegion: true,
              child: Text(
                lines[k],
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(height: 1.35),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Say them out loud or in your head. Take your time.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted),
            ),
          ],
        );
      case MomentStepKind.write:
        final controller = _writing.putIfAbsent(i, TextEditingController.new);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Text(lines.first, style: TextStyle(color: c.muted, height: 1.5)),
            const SizedBox(height: 14),
            Expanded(
              child: TextField(
                controller: controller,
                maxLines: null,
                expands: true,
                maxLength: journalMaxChars,
                textAlignVertical: TextAlignVertical.top,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Start anywhere…',
                  filled: true,
                  fillColor: c.surface2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Saved to your journal when you tap Done. Only you can see it.',
              style: TextStyle(color: c.faint, fontSize: 12),
            ),
            const SizedBox(height: 12),
          ],
        );
      case MomentStepKind.rest:
        return Column(
          children: [
            Expanded(
              child: Center(
                child: MoonImage(
                  size: 200,
                  glow: 0.5 + 0.5 * math.sin(into / 10 * 2 * math.pi),
                  turn: into / 600,
                ),
              ),
            ),
            Semantics(
              liveRegion: true,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 600),
                child: Text(
                  lineAt(),
                  key: ValueKey(lineAt()),
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(height: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        );
    }
  }
}

class _OutlineRow extends StatelessWidget {
  const _OutlineRow({
    required this.number,
    required this.title,
    required this.detail,
    required this.last,
  });

  final int number;
  final String title;
  final String detail;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.surface2,
                  border: Border.all(color: c.line),
                ),
                child: Text(
                  '$number',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
              if (!last)
                Expanded(child: Container(width: 2, color: c.line)),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(detail, style: TextStyle(color: c.muted, fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One bar per step: done ones full, the current one filling.
class _Segments extends StatelessWidget {
  const _Segments({
    required this.steps,
    required this.current,
    required this.progress,
  });

  final List<MomentStep> steps;
  final int current;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Row(
      children: [
        for (final (i, s) in steps.indexed) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            flex: s.seconds,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: i < current ? 1 : (i == current ? progress : 0),
                minHeight: 4,
                color: c.ring,
                backgroundColor: c.line,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
