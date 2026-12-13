import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';

/// The quiet card at the foot of Write it down: pages are private, and a tap
/// says how they are kept.
class PrivacyCard extends StatelessWidget {
  const PrivacyCard({super.key, required this.book});

  final JournalBook? book;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return MmCard(
      key: const Key('privacy-note'),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      onTap: () => showPrivacySheet(context, book),
      child: Row(
        children: [
          _Badge(icon: Icons.lock_outline_rounded, color: c.moonLit),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Private to you',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  'Saved on this phone and in your account.',
                  style: TextStyle(color: c.muted, fontSize: 12.5, height: 1.3),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.faint),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: c.surface2,
        shape: BoxShape.circle,
        border: Border.all(color: c.line),
      ),
      child: Icon(icon, size: 18, color: color),
    );
  }
}

/// How pages are kept, in plain words, with where the backup stands.
Future<void> showPrivacySheet(BuildContext context, JournalBook? book) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => MmThemed(child: _PrivacySheet(waiting: book?.unsynced ?? 0)),
  );
}

class _PrivacySheet extends StatelessWidget {
  const _PrivacySheet({required this.waiting});

  final int waiting;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).bottomSheetTheme.backgroundColor ?? c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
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
              Text(
                'How your pages are kept',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              const _Point(
                icon: Icons.phone_android_rounded,
                title: 'On this phone first',
                body: 'Every page is saved here, then backed up to your '
                    'MindMate account.',
              ),
              const _Point(
                icon: Icons.lock_outline_rounded,
                title: 'Only you can open them',
                body: 'Pages belong to your account. They are not end-to-end '
                    'encrypted, so keep passwords and card numbers out.',
              ),
              const _Point(
                icon: Icons.delete_outline_rounded,
                title: 'You decide',
                body: 'Delete a page any time. Deleting your account removes '
                    'them all.',
              ),
              const _Point(
                icon: Icons.mic_none_rounded,
                title: 'Prefer to speak?',
                body: 'Tap the microphone on your keyboard.',
              ),
              if (waiting > 0) ...[
                const SizedBox(height: 4),
                DecoratedBox(
                  key: const Key('privacy-waiting'),
                  decoration: BoxDecoration(
                    color: c.surface2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.line),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(Icons.cloud_upload_outlined, size: 18, color: c.muted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            waiting == 1
                                ? '1 change is waiting to back up. It is safe '
                                      'on this phone and goes up on its own.'
                                : '$waiting changes are waiting to back up. '
                                      'They are safe on this phone and go up '
                                      'on their own.',
                            style: TextStyle(
                              color: c.muted,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('privacy-close'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it'),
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
          _Badge(icon: icon, color: c.moonLit),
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
