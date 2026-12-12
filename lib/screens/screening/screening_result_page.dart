import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../widgets/help_card.dart';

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
    return _meaningForSeverity;
  }

  String get _meaningForSeverity => switch (result.severity) {
    Severity.minimal =>
      'Your answers show few signs right now. Keep doing what helps you.',
    Severity.mild =>
      'Your answers show some signs. It can help to keep an eye on how you '
          'feel over the next weeks.',
    Severity.moderate =>
      'Your answers show a fair number of signs. Talking to a doctor or a '
          'counsellor could help.',
    Severity.moderatelySevere || Severity.severe =>
      'Your answers show a lot of signs. Please talk to a doctor or a '
          'counsellor soon. You can also call the helpline below.',
  };

  bool get _showHelp =>
      result.needsSafetyCheck ||
      result.severity == Severity.moderatelySevere ||
      result.severity == Severity.severe;

  @override
  Widget build(BuildContext context) {
    final instrument = result.instrument;
    return Scaffold(
      appBar: AppBar(title: Text('${instrument.title} result')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (result.needsSafetyCheck) ...[
            const Text(
              'Thank you for answering honestly. You said you have had '
              'thoughts of being better off dead or of hurting yourself. '
              'You do not have to carry this alone. Please reach out now.',
              style: TextStyle(fontSize: 16, height: 1.4),
            ),
            const SizedBox(height: 12),
            const HelpCard(),
            const SizedBox(height: 24),
          ],
          Text(
            'Score: ${result.score} of ${instrument.maxScore}',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Level: ${result.severity.label}',
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 16),
          Text(_meaning, style: const TextStyle(fontSize: 16, height: 1.4)),
          if (_showHelp && !result.needsSafetyCheck) ...[
            const SizedBox(height: 16),
            const HelpCard(),
          ],
          const SizedBox(height: 16),
          const Text(
            'This is a screening, not a diagnosis.',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 8),
          FutureBuilder<bool>(
            future: saved,
            builder: (context, snap) {
              if (!snap.hasData) return const SizedBox.shrink();
              return Text(
                snap.data!
                    ? 'Saved to your account.'
                    : 'Not saved to your account this time.',
                key: const ValueKey('save-status'),
                style: Theme.of(context).textTheme.bodySmall,
              );
            },
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
