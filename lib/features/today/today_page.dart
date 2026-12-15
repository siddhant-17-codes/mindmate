import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/clock.dart';
import '../../app/nav.dart';
import '../../app/theme/mm_colors.dart';
import '../../ui/adaptive.dart';
import '../../ui/irene_moon.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import '../../ui/moon_phase.dart';
import '../../ui/sky_header.dart';
import '../../widgets/help_card.dart';
import '../checkin/checkin_store.dart';
import '../pattern/pattern_data.dart';
import '../practices/step_card.dart';
import '../shell/dock.dart';
import '../signal/signal_card.dart';

/// The first name to greet the person by, from their profile.
final firstNameProvider = StreamProvider<String?>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return Stream.value(null);
  String? first(Object? v) {
    final s = v is String ? v.trim() : '';
    return s.isEmpty ? null : s.split(RegExp(r'\s+')).first;
  }

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .map((d) {
        final data = d.data() ?? const {};
        return first(data['name']) ??
            first(data['username']) ??
            first(user.displayName);
      })
      .handleError((Object _) {});
});

String greetingFor(DateTime time) => greetingAt(time);

/// "Saturday, 12 December · 9:05 am".
String todayLine(DateTime time) =>
    '${DateFormat('EEEE, d MMMM').format(time)} · '
    '${DateFormat('h:mm a').format(time).toLowerCase()}';

/// Opens the helpline sheet. Used by the Help button on Today.
Future<void> showHelpSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final c = MmColors.of(context);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Need to talk to someone now?',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'A trained counsellor is free to call, any time, in your '
                'language. If you are in danger right now, call 112.',
                style: TextStyle(color: c.muted, height: 1.45),
              ),
              const SizedBox(height: 16),
              const HelpCard(),
            ],
          ),
        ),
      );
    },
  );
}

class TodayPage extends ConsumerWidget {
  const TodayPage({super.key, this.now});

  /// The current time, for tests.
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
    final time =
        now ?? ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final name = ref.watch(firstNameProvider).valueOrNull;
    final checkins = ref.watch(recentCheckinsProvider).valueOrNull ?? const [];
    final todayKey = checkinDay(time);
    final match = checkins.where((x) => x.day == todayKey).toList();
    final todays = match.isEmpty ? null : match.first;
    final week = weekMoods(checkins, time);
    // Today shows the most important signal; Pattern lists them all.
    final signals = [...ref.watch(earlySignalProvider).visible]
      ..sort((a, b) => b.signal.level.index.compareTo(a.signal.level.index));
    final letters = [
      for (var i = 6; i >= 0; i--)
        DateFormat('E').format(time.subtract(Duration(days: i)))[0],
    ];

    final size = MediaQuery.sizeOf(context);
    // The page stretches to the screen: taller phones get roomier cards and
    // the gaps between them grow a little, so no empty band is left above the
    // dock. A tablet is treated as the tallest phone. Wide windows put the
    // cards in two columns.
    final tablet = size.width >= 600;
    double room(double small, double tall) =>
        MmLayout.scale(tablet ? 1000 : size.height, small, tall);
    final gap = tablet ? 14.0 : 12.0;
    final wide = MmLayout.twoColumns(size.width);

    // Space left over on a tall screen goes into the sky at the top, so the
    // cards stay together instead of drifting apart.
    Widget grow() => Flexible(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: tablet ? 220 : 140),
        child: const SizedBox.expand(),
      ),
    );

    final checkinCard = todays == null
        ? _AskCard(room: room)
        : _DoneCard(today: todays, history: checkins);
    final signalCards = [
      for (final shown in signals.take(1)) ...[
        SizedBox(height: gap),
        SignalCard(
          shown: shown,
          onSeeWhy: () =>
              ref.read(shellTabProvider.notifier).state = DockTab.pattern,
        ),
      ],
    ];
    final stepCard = StepCard(day: todayKey, mood: todays?.mood);
    final ireneText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Talk to Irene',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text('AI companion, not a person', style: text.bodySmall),
      ],
    );
    final ireneCard = MmCard(
      padding: EdgeInsets.fromLTRB(14, room(10, 14), 14, room(14, 18)),
      onTap: () => Nav.push('/chat'),
      child: wide
          ? Row(
              children: [
                IreneMoon(size: room(54, 64)),
                const SizedBox(width: 14),
                Expanded(child: ireneText),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IreneMoon(size: room(54, 64)),
                const SizedBox(height: 4),
                ireneText,
              ],
            ),
    );
    final screeningCard = MmCard(
      padding: EdgeInsets.all(room(14, 18)),
      onTap: () => Nav.push('/screening'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.fact_check_outlined, color: c.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mood and worry check',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text('PHQ-9 and GAD-7 · 2 minutes each', style: text.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: c.faint),
        ],
      ),
    );

    final header = SkyHeader(
      padding: EdgeInsets.fromLTRB(20, room(8, 20), 12, room(48, 60)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  todayLine(time),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.muted,
                  ),
                ),
              ),
              _HelpButton(onTap: () => showHelpSheet(context)),
            ],
          ),
          SizedBox(height: room(14, 22)),
          Text(
            name == null
                ? '${greetingFor(time)}.'
                : '${greetingFor(time)},\n$name',
            style: text.headlineMedium?.copyWith(
              fontSize: room(31, 34),
              height: 1.12,
            ),
          ),
          grow(),
          SizedBox(height: room(20, 28)),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: _WeekDay(
                        letter: letters[i],
                        mood: week[i],
                        today: i == 6,
                        scale: room(1, 1.15),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final cards = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    checkinCard,
                    ...signalCards,
                    SizedBox(height: gap),
                    screeningCard,
                  ],
                ),
              ),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  children: [stepCard, SizedBox(height: gap), ireneCard],
                ),
              ),
            ],
          )
        : Column(
            children: [
              checkinCard,
              ...signalCards,
              SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: stepCard),
                    SizedBox(width: gap),
                    Expanded(child: ireneCard),
                  ],
                ),
              ),
              SizedBox(height: gap),
              screeningCard,
            ],
          );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            // At least as tall as the screen, so the cards can spread out.
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(child: header),
                  Transform.translate(
                    // The first card rises into the sky.
                    offset: const Offset(0, -26),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        Dock.height - 12,
                      ),
                      child: cards,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpButton extends StatelessWidget {
  const _HelpButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Material(
        color: c.help,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.support_outlined, size: 18, color: c.onHelp),
                const SizedBox(width: 6),
                Text(
                  'Help',
                  style: TextStyle(
                    color: c.onHelp,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.letter,
    required this.mood,
    required this.today,
    this.scale = 1,
  });

  final String letter;
  final int mood;
  final bool today;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Column(
      children: [
        Container(
          width: 34 * scale,
          height: 34 * scale,
          alignment: Alignment.center,
          decoration: today
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.accent.withValues(alpha: 0.14),
                  border: Border.all(color: c.accent, width: 1.5),
                )
              : null,
          child: MoonPhase(level: mood, size: 24 * scale),
        ),
        const SizedBox(height: 7),
        Text(
          letter,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: today ? c.accent : c.muted,
          ),
        ),
      ],
    );
  }
}

class _AskCard extends StatelessWidget {
  const _AskCard({required this.room});

  /// Picks the small-phone or tall-phone value of a size.
  final double Function(double small, double tall) room;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    return MmCard(
      padding: EdgeInsets.all(room(16, 20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  "How's your sky today?",
                  style: text.headlineSmall?.copyWith(fontSize: 21),
                ),
              ),
              Text('15 sec', style: TextStyle(fontSize: 12, color: c.faint)),
            ],
          ),
          SizedBox(height: room(14, 18)),
          Row(
            children: [
              for (var i = 1; i <= 5; i++) ...[
                if (i > 1) const SizedBox(width: 7),
                Expanded(
                  child: Material(
                    color: c.surface2,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Nav.push('/checkin', extra: i),
                      child: SizedBox(
                        height: room(76, 92),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            MoonPhase(level: i, size: room(28, 34)),
                            SizedBox(height: room(8, 10)),
                            Text(
                              moodNames[i - 1],
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: c.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DoneCard extends StatelessWidget {
  const _DoneCard({required this.today, required this.history});

  final Checkin today;
  final List<Checkin> history;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final mirror = mirrorFor(today, history);
    return MmCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MoonPhase(level: today.mood, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "TODAY'S SKY",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                        color: c.faint,
                      ),
                    ),
                    Text(
                      moodNames[today.mood - 1],
                      style: text.headlineSmall?.copyWith(fontSize: 22),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => Nav.push('/checkin', extra: today),
                child: Text(
                  'Edit',
                  style: TextStyle(
                    color: c.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            mirror.title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(mirror.detail, style: TextStyle(color: c.muted, height: 1.45)),
        ],
      ),
    );
  }
}
