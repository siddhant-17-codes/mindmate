import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import '../../widgets/help_card.dart';
import 'screening_choice_page.dart';

/// "moderately severe" -> "Moderately severe".
String bandName(Severity s) {
  final l = s.label;
  return l[0].toUpperCase() + l.substring(1);
}

/// Shows a screening result. A risk answer on PHQ-9 item 9 puts the help card
/// first; no reassuring message is ever shown in that case.
class ScreeningResultPage extends StatelessWidget {
  const ScreeningResultPage({
    super.key,
    required this.result,
    required this.saved,
  });

  final ScreeningResult result;
  final Future<bool> saved;

  String get _meaning {
    // A risk answer is never followed by a reassuring line, whatever the
    // total score.
    if (result.needsSafetyCheck) {
      return 'Your answer to the last question matters more than the total. '
          'Please talk to someone you trust, a doctor or the helpline today.';
    }
    return switch (result.severity) {
      Severity.minimal =>
        'Your answers show few signs right now. Keep doing what helps you.',
      Severity.mild =>
        'Your answers show some signs. It can help to keep an eye on how '
            'you feel over the next weeks.',
      Severity.moderate =>
        'Your answers show a fair number of signs. Talking to a doctor or '
            'a counsellor could help.',
      Severity.moderatelySevere || Severity.severe =>
        'Your answers show a lot of signs. Please talk to a doctor or a '
            'counsellor soon. You can also call the helpline below.',
    };
  }

  bool get _showHelp =>
      result.needsSafetyCheck ||
      result.severity == Severity.moderatelySevere ||
      result.severity == Severity.severe;

  @override
  Widget build(BuildContext context) {
    final instrument = result.instrument;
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
                    title: screeningName(instrument),
                    detail: instrument.title,
                    close: true,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (result.needsSafetyCheck) ...[
                          const HelpCard(
                            message:
                                "You told us you've had thoughts of being "
                                "better off dead or of hurting yourself. You "
                                "don't have to carry that alone.",
                          ),
                          const SizedBox(height: 12),
                        ],
                        MmCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${result.score}',
                                    key: const ValueKey('score'),
                                    style: text.displaySmall?.copyWith(
                                      fontSize: 60,
                                      height: 0.95,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            bandName(result.severity),
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: c.accent,
                                            ),
                                          ),
                                          Text(
                                            '${result.score} of '
                                            '${instrument.maxScore}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: c.faint,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _meaning,
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 1.5,
                                  color: c.muted,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _Bands(result: result),
                              const SizedBox(height: 14),
                              Text(
                                'This is a screening, not a diagnosis.',
                                style: TextStyle(fontSize: 13, color: c.faint),
                              ),
                            ],
                          ),
                        ),
                        if (_showHelp && !result.needsSafetyCheck) ...[
                          const SizedBox(height: 12),
                          const HelpCard(),
                        ],
                        const SizedBox(height: 14),
                        FutureBuilder<bool>(
                          future: saved,
                          builder: (context, snap) {
                            if (!snap.hasData) return const SizedBox.shrink();
                            return Text(
                              snap.data!
                                  ? 'Saved to your account.'
                                  : 'Not saved to your account this time.',
                              key: const ValueKey('save-status'),
                              textAlign: TextAlign.center,
                              style: text.bodySmall,
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        MmButton.primary(
                          label: 'Done',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Next check in 2 weeks · ${instrument.title} '
                          '(${screeningFullName(instrument)}) is a '
                          'public-domain questionnaire',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: c.faint),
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

/// The bands of the instrument as a bar, with the person's band lit.
class _Bands extends StatelessWidget {
  const _Bands({required this.result});

  final ScreeningResult result;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final phq = result.instrument == Instrument.phq9;
    final bands = phq
        ? const [
            (Severity.minimal, 'None', 5),
            (Severity.mild, 'Mild', 5),
            (Severity.moderate, 'Moderate', 5),
            (Severity.moderatelySevere, 'Mod.-sev.', 5),
            (Severity.severe, 'Severe', 8),
          ]
        : const [
            (Severity.minimal, 'None', 5),
            (Severity.mild, 'Mild', 5),
            (Severity.moderate, 'Moderate', 5),
            (Severity.severe, 'Severe', 7),
          ];
    return Row(
      children: [
        for (var i = 0; i < bands.length; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            flex: bands[i].$3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: bands[i].$1 == result.severity
                        ? c.accent
                        : c.surface2,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  bands[i].$2,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: bands[i].$1 == result.severity
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: bands[i].$1 == result.severity ? c.text : c.faint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
