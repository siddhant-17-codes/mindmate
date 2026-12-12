import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import 'screening_page.dart';

/// The friendly name of each screening.
String screeningName(Instrument i) =>
    i == Instrument.phq9 ? 'Low-mood check' : 'Worry check';

/// What the short code stands for.
String screeningFullName(Instrument i) => i == Instrument.phq9
    ? 'Patient Health Questionnaire-9'
    : 'Generalized Anxiety Disorder-7';

/// What the questionnaire is, in plain words.
String screeningAbout(Instrument i) => i == Instrument.phq9
    ? 'PHQ-9 stands for Patient Health Questionnaire-9. Doctors around the '
          'world use these 9 questions to check for signs of low mood and '
          'depression.'
    : 'GAD-7 stands for Generalized Anxiety Disorder-7. Doctors use these 7 '
          'questions to check for signs of anxiety and constant worry.';

/// Why MindMate suggests it.
String screeningWhy(Instrument i) => i == Instrument.phq9
    ? 'Daily check-ins show how today feels. This looks back over two weeks, '
          'so you can see whether low mood is staying with you, and how it '
          'changes over time.'
    : 'Some worry is normal. This looks back over two weeks, so you can see '
          'whether worry is taking up more of your days, and how it changes '
          'over time.';

/// Opens the sheet that explains a screening.
Future<void> showScreeningInfo(BuildContext context, Instrument i) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final c = MmColors.of(context);
      final text = Theme.of(context).textTheme;
      Widget part(String title, String body) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
            ),
          ],
        ),
      );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('About the ${screeningName(i).toLowerCase()}',
                  style: text.headlineSmall),
              const SizedBox(height: 4),
              Text(
                '${i.title} · ${screeningFullName(i)}',
                style: TextStyle(fontSize: 13, color: c.faint),
              ),
              part('What it is', screeningAbout(i)),
              part('Why MindMate suggests it', screeningWhy(i)),
              part(
                'What it is not',
                'It is not a diagnosis. Only a doctor or counsellor can '
                    'diagnose. If your answers show a lot of signs, MindMate '
                    'will point you to people who can help.',
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// A small header row used by the screening screens: back, name, instrument.
class ScreeningTopBar extends StatelessWidget {
  const ScreeningTopBar({
    super.key,
    required this.title,
    this.detail,
    required this.onBack,
    this.close = false,
  });

  final String title;
  final String? detail;
  final VoidCallback onBack;
  final bool close;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Row(
      children: [
        IconButton(
          tooltip: close ? 'Close' : 'Back',
          onPressed: onBack,
          icon: Icon(close ? Icons.close : Icons.arrow_back, color: c.text),
        ),
        Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        if (detail != null)
          Text(' · $detail', style: TextStyle(fontSize: 14, color: c.faint)),
      ],
    );
  }
}

/// The soft sky behind the top of the screening screens.
class ScreeningBackdrop extends StatelessWidget {
  const ScreeningBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.skyTop, c.ground],
          stops: const [0, 0.3],
        ),
      ),
      child: SafeArea(child: child),
    );
  }
}

/// Lets the person pick a screening: PHQ-9 (low mood) or GAD-7 (worry).
class ScreeningChoicePage extends StatelessWidget {
  const ScreeningChoicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          return Scaffold(
            body: ScreeningBackdrop(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
                children: [
                  ScreeningTopBar(
                    title: 'Mood and worry check',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'How have the last two weeks been?',
                          style: text.headlineMedium,
                        ),
                        const SizedBox(height: 10),
                        Text.rich(
                          TextSpan(
                            text:
                                'Two short, well-known questionnaires that '
                                'doctors use. They help you notice how you '
                                'have been. They are not a diagnosis. Tap ',
                            children: [
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Icon(
                                  Icons.info_outline,
                                  size: 17,
                                  color: c.accent,
                                  semanticLabel: 'the info button',
                                ),
                              ),
                              const TextSpan(text: ' to learn more.'),
                            ],
                          ),
                          style: TextStyle(
                            color: c.muted,
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const _ChoiceCard(
                          instrument: Instrument.phq9,
                          icon: Icons.cloud_outlined,
                          subtitle: 'PHQ-9 · 9 questions · about 2 minutes',
                        ),
                        const SizedBox(height: 12),
                        const _ChoiceCard(
                          instrument: Instrument.gad7,
                          icon: Icons.air,
                          subtitle: 'GAD-7 · 7 questions · about 2 minutes',
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Taking one every two weeks shows how things '
                          'change. Your answers stay in your account.',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.instrument,
    required this.icon,
    required this.subtitle,
  });

  final Instrument instrument;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return MmCard(
      padding: const EdgeInsets.all(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ScreeningPage(instrument: instrument),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: c.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  screeningName(instrument),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          IconButton(
            tooltip: 'What is ${instrument.title}?',
            onPressed: () => showScreeningInfo(context, instrument),
            icon: Icon(Icons.info_outline, color: c.accent),
          ),
          Icon(Icons.chevron_right, color: c.faint),
        ],
      ),
    );
  }
}
