import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/irene_moon.dart';
import '../../ui/mm_themed.dart';
import 'irene_history_store.dart';
import 'irene_settings.dart';
import 'past_chats_sheet.dart';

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
                      'Kept on this phone and saved to your MindMate account, '
                      'so they come back on a new phone. Irene reads only the '
                      'last day or so of a chat when she answers. A page from '
                      'Write it down goes to her only when you choose "Talk '
                      'to Irene about this".',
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
                                'Share my check-ins with Irene',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            MoonSwitch(
                              key: const Key('irene-sees-pattern'),
                              value: sees,
                              onChanged:
                                  (v) => ref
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
                const SizedBox(height: 10),
                Center(
                  child: TextButton.icon(
                    key: const Key('irene-delete-all'),
                    onPressed: () => _deleteAll(context, ref),
                    style: TextButton.styleFrom(foregroundColor: c.muted),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Delete all my chats with Irene'),
                  ),
                ),
                const SizedBox(height: 8),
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

Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
  final history = await ref.read(ireneHistoryProvider.future);
  if (!context.mounted) return;
  if (history.archive.conversations.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('There are no chats to delete.')),
    );
    return;
  }
  final yes = await confirmIreneDelete(
    context,
    title: 'Delete all chats?',
    body:
        'Every chat with Irene is removed from this phone and from your '
        'account. This cannot be undone.',
    action: 'Delete all',
  );
  if (!yes) return;
  history.clear();
  if (context.mounted) Navigator.pop(context);
}

/// An on/off switch that stays easy to see in Night and Day: an outlined
/// track with a solid knob when off, the moon's colour when on, and the
/// word beside it.
class MoonSwitch extends StatelessWidget {
  const MoonSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final night = c.shadow.isEmpty;
    final on = c.accent;
    return Semantics(
      toggled: value,
      button: true,
      label: value ? 'On' : 'Off',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value ? 'On' : 'Off',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: value ? c.text : c.muted,
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 50,
                height: 30,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: value ? on : c.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: value ? on : c.muted,
                    width: 1.6,
                  ),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  alignment:
                      value ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    width: 21,
                    height: 21,
                    decoration: BoxDecoration(
                      color: value ? (night ? c.ground : Colors.white) : c.muted,
                      shape: BoxShape.circle,
                    ),
                    child:
                        value
                            ? Icon(Icons.check_rounded, size: 14, color: on)
                            : null,
                  ),
                ),
              ),
            ],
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
