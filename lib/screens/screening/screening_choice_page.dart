import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import 'screening_page.dart';

/// Lets the person pick a screening: PHQ-9 (low mood) or GAD-7 (worry).
class ScreeningChoicePage extends StatelessWidget {
  const ScreeningChoicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Check in with yourself')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'These are standard screening questionnaires used by doctors. '
            'They help you notice how you have been, but they are not a '
            'diagnosis.',
          ),
          const SizedBox(height: 16),
          _ChoiceCard(
            instrument: Instrument.phq9,
            title: 'Low mood check',
            subtitle: 'PHQ-9 · 9 questions · about 2 minutes',
          ),
          _ChoiceCard(
            instrument: Instrument.gad7,
            title: 'Worry check',
            subtitle: 'GAD-7 · 7 questions · about 2 minutes',
          ),
        ],
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.instrument,
    required this.title,
    required this.subtitle,
  });

  final Instrument instrument;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ScreeningPage(instrument: instrument),
          ),
        ),
      ),
    );
  }
}
