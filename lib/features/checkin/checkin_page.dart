import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/nav.dart';
import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_phase.dart';
import '../../widgets/help_card.dart';
import 'checkin_store.dart';

/// The daily check-in: mood, energy, sleep, tags or a note, then the mirror.
class CheckinPage extends ConsumerStatefulWidget {
  const CheckinPage({super.key, this.initialMood, this.editing, this.now});

  /// The mood tapped on Today.
  final int? initialMood;

  /// Today's saved check-in, when changing it.
  final Checkin? editing;

  /// The current time, for tests.
  final DateTime? now;

  @override
  ConsumerState<CheckinPage> createState() => _CheckinPageState();
}

class _CheckinPageState extends ConsumerState<CheckinPage> {
  late int _mood;
  int? _energy;
  int? _sleep;
  late Set<String> _tags;
  late final TextEditingController _note;
  bool _showNote = false;
  bool _saving = false;
  String? _error;
  Mirror? _mirror;
  bool _risk = false;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _mood = e?.mood ?? widget.initialMood ?? 3;
    _energy = e?.energy;
    _sleep = sleepChoiceFor(e?.sleepHours);
    _tags = {...?e?.tags};
    _note = TextEditingController(text: e?.note ?? '');
    _showNote = (e?.note ?? '').isNotEmpty;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String get _day =>
      widget.editing?.day ?? checkinDay(widget.now ?? DateTime.now());

  List<Checkin> get _history =>
      ref.read(recentCheckinsProvider).valueOrNull ?? const [];

  Future<void> _save() async {
    final history = _history;
    final checkin = Checkin(
      day: _day,
      mood: _mood,
      energy: _energy,
      sleepHours: _sleep == null ? null : sleepChoices[_sleep!].hours,
      tags: [
        for (final t in checkinTags)
          if (_tags.contains(t)) t,
      ],
      note: _showNote ? _note.text : null,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(checkinStoreProvider)
          .save(checkin, isNew: !history.any((c) => c.day == checkin.day));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save your check-in. Try again in a moment.';
      });
      return;
    }
    final note = checkin.note?.trim() ?? '';
    var risk = false;
    if (note.isNotEmpty) {
      final rules = await ref.read(safetyRulesProvider.future);
      risk = rules != null && rules.check(note).level != RiskLevel.none;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _risk = risk;
      _mirror = mirrorFor(checkin, history);
    });
  }

  void _close() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) {
          final screen = MediaQuery.sizeOf(context).height;
          final saved = _mirror != null;
          final days = {for (final c in _history) c.day, _day}.length;
          return Scaffold(
            body: Column(
              children: [
                _Scene(
                  mood: _mood,
                  height: math.min(saved ? 220.0 : 248.0, screen * 0.28),
                  label: 'Check-in · day $days',
                  onClose: _close,
                ),
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: saved ? _result(context) : _form(context),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _form(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    const gap = SizedBox(height: 20);

    Widget heading(String title, String? side) => Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        if (side != null)
          Text(side, style: TextStyle(fontSize: 13, color: c.muted)),
      ],
    );

    Widget chip(String label, bool on, VoidCallback onTap, {double r = 22}) {
      return Material(
        color: on ? c.text : c.surface2,
        borderRadius: BorderRadius.circular(r),
        child: InkWell(
          borderRadius: BorderRadius.circular(r),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 15),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: on ? c.ground : c.text,
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                moodNames[_mood - 1],
                style: text.headlineMedium?.copyWith(fontSize: 30),
              ),
            ),
            Text('Mood', style: TextStyle(fontSize: 13, color: c.faint)),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(
          label: 'Mood',
          child: Row(
            children: [
              for (var i = 1; i <= 5; i++) ...[
                if (i > 1) const SizedBox(width: 7),
                Expanded(
                  child: Semantics(
                    selected: _mood == i,
                    button: true,
                    label: moodNames[i - 1],
                    excludeSemantics: true,
                    child: Material(
                      color: _mood == i
                          ? c.accent.withValues(alpha: 0.16)
                          : c.surface2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: _mood == i
                            ? BorderSide(color: c.accent, width: 1.5)
                            : BorderSide.none,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(() => _mood = i),
                        child: SizedBox(
                          height: 60,
                          child: Center(child: MoonPhase(level: i, size: 26)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        gap,
        heading(
          'Energy',
          _energy == null ? 'optional' : energyNames[_energy! - 1],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 1; i <= 5; i++) ...[
              if (i > 1) const SizedBox(width: 6),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: _energy == i,
                  label: 'Energy ${energyNames[i - 1]}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () =>
                        setState(() => _energy = _energy == i ? null : i),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: _energy != null && i <= _energy!
                            ? c.accent
                            : c.surface2,
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(i == 1 ? 14 : 6),
                          right: Radius.circular(i == 5 ? 14 : 6),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        gap,
        heading('Sleep last night', _sleep == null ? 'optional' : null),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < sleepChoices.length; i++) ...[
              if (i > 0) const SizedBox(width: 7),
              Expanded(
                child: chip(
                  sleepChoices[i].label,
                  _sleep == i,
                  () => setState(() => _sleep = _sleep == i ? null : i),
                  r: 14,
                ),
              ),
            ],
          ],
        ),
        gap,
        heading("What's on your mind?", 'optional'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final t in checkinTags)
              chip(
                tagLabel(t),
                _tags.contains(t),
                () => setState(
                  () => _tags.contains(t) ? _tags.remove(t) : _tags.add(t),
                ),
              ),
            chip(
              '+ Note',
              _showNote,
              () => setState(() => _showNote = !_showNote),
            ),
          ],
        ),
        if (_showNote) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            minLines: 2,
            maxLines: 5,
            maxLength: checkinNoteMax,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'A few words about today',
              counterText: '',
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 14),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 24),
        MmButton.primary(
          label: 'Save check-in',
          busy: _saving,
          onPressed: _save,
        ),
        ],
      ),
    );
  }

  Widget _result(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final m = _mirror!;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight - 24),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_risk) ...[const HelpCard(), const SizedBox(height: 18)],
                Text(
                  m.isPattern ? 'FROM YOUR CHECK-INS' : 'SAVED',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.7,
                    color: c.accent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(m.title, style: text.headlineMedium),
                const SizedBox(height: 12),
                Text(
                  m.detail,
                  style: TextStyle(fontSize: 16, height: 1.6, color: c.muted),
                ),
                if (m.isPattern) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Based on ${m.basedOn} check-ins · sharper with every day',
                    style: TextStyle(fontSize: 12, color: c.faint),
                  ),
                ],
                const Spacer(),
                const SizedBox(height: 24),
                MmButton.primary(label: 'Back to Today', onPressed: _close),
                const SizedBox(height: 12),
                MmButton.secondary(
                  label: 'Talk to Irene',
                  onPressed: () => Nav.replace('/chat'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The sky at the top of the check-in. It brightens with the mood.
class _Scene extends StatelessWidget {
  const _Scene({
    required this.mood,
    required this.height,
    required this.label,
    required this.onClose,
  });

  final int mood;
  final double height;
  final String label;
  final VoidCallback onClose;

  static const _nightSky = [
    [Color(0xFF08091A), Color(0xFF14153A)],
    [Color(0xFF0B0C1F), Color(0xFF1F1B4C)],
    [Color(0xFF0F1030), Color(0xFF2E2763)],
    [Color(0xFF15153D), Color(0xFF46356F)],
    [Color(0xFF1C1A48), Color(0xFF6B4A7E)],
  ];
  static const _daySky = [
    [Color(0xFFD9D9E8), Color(0xFFE6E5EF)],
    [Color(0xFFDEDDF2), Color(0xFFECE6F0)],
    [Color(0xFFE2E1F6), Color(0xFFF4E5E4)],
    [Color(0xFFE5E3F8), Color(0xFFFAE2D4)],
    [Color(0xFFE8E6FA), Color(0xFFFFDFC2)],
  ];

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final night = c.shadow.isEmpty;
    final sky = (night ? _nightSky : _daySky)[mood - 1];
    final moonSize = math.min(112.0, height * 0.45);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sky[0], sky[1], c.ground],
          stops: const [0, 0.78, 1],
        ),
      ),
      child: CustomPaint(
        painter: _StarsPainter(c, mood, night),
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Positioned(
                left: 6,
                top: 4,
                child: IconButton(
                  tooltip: 'Close check-in',
                  onPressed: onClose,
                  icon: Icon(Icons.close, color: c.text),
                ),
              ),
              Positioned(
                right: 20,
                top: 17,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.muted,
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(0, 0.15),
                child: MoonPhase(level: mood, size: moonSize),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarsPainter extends CustomPainter {
  _StarsPainter(this.c, this.mood, this.night);

  final MmColors c;
  final int mood;
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    final glowAlpha = 0.06 + (mood - 1) * 0.11;
    final center = Offset(size.width / 2, size.height * 0.5);
    canvas.drawCircle(
      center,
      size.height * 0.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            c.moonLit.withValues(alpha: glowAlpha),
            c.moonLit.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: size.height * 0.45)),
    );
    final rnd = math.Random(11);
    final fade = 1 - (mood - 1) * 0.22;
    for (var i = 0; i < 14; i++) {
      final paint = Paint()
        ..color = (night ? c.text : c.faint).withValues(
          alpha: fade * (0.4 + (i % 3) * 0.25),
        );
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height * 0.8),
        1,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) =>
      old.mood != mood || old.night != night || old.c != c;
}
