import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/irene_moon.dart';
import '../../ui/mm_themed.dart';
import 'irene_settings.dart';

/// How Irene works, in plain words, and the one choice the person makes:
/// whether she may see a summary of recent check-ins.
Future<void> showAboutIrene(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const MmThemed(child: AboutIreneSheet()),
  );
}

class AboutIreneSheet extends ConsumerWidget {
  const AboutIreneSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final sees = ref.watch(ireneSeesPatternProvider);
    final preview = ref.watch(ireneContextPreviewProvider);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).bottomSheetTheme.backgroundColor ?? c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 32,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: c.faint,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    const IreneMoon(size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'About Irene',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const _Point(
                  icon: Icons.auto_awesome_outlined,
                  title: 'An AI, not a person',
                  body:
                      'Irene answers using AI language models. Sometimes she '
                      'answers with supportive replies written ahead of time '
                      'for MindMate.',
                ),
                const _Point(
                  icon: Icons.favorite_border_rounded,
                  title: 'What she can and cannot do',
                  body:
                      'She listens, helps you make sense of things and '
                      'suggests small steps. She is not a therapist and never '
                      'diagnoses. In a crisis, MindMate shows Tele-MANAS '
                      '(14416), free and open all day.',
                ),
                const _Point(
                  icon: Icons.lock_outline_rounded,
                  title: 'Your chats',
                  body:
                      'Saved under your MindMate account, and deleted when '
                      'you delete your account. A page from Write it down '
                      'goes to Irene only when you choose "Talk to Irene".',
                ),
                const SizedBox(height: 2),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.surface2,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.line),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 6, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Let Irene see my recent check-ins',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Switch(
                              key: const Key('irene-sees-pattern'),
                              value: sees,
                              onChanged: (v) => ref
                                  .read(ireneSeesPatternProvider.notifier)
                                  .set(v),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            sees
                                ? 'Irene gets exactly this, and never your '
                                      'notes:'
                                : 'Off. If you turn it on, Irene gets a short '
                                      'summary like the one below, never your '
                                      'notes:',
                            style: TextStyle(
                              color: c.muted,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          key: const Key('irene-context-preview'),
                          width: double.infinity,
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: c.line),
                          ),
                          child: Text(
                            preview ?? 'No check-ins in the last 7 days yet.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: preview == null ? c.faint : c.text,
                              fontStyle:
                                  preview == null ? FontStyle.italic : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('irene-about-close'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Got it'),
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

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: c.surface2,
              shape: BoxShape.circle,
              border: Border.all(color: c.line),
            ),
            child: Icon(icon, size: 18, color: c.moonLit),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(color: c.muted, fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
