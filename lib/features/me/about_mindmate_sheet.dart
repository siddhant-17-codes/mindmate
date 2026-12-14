import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_info.dart';
import '../../app/theme/mm_colors.dart';
import '../../ui/mm_logo.dart';
import '../../ui/mm_themed.dart';
import '../../ui/notify.dart';
import '../../services/update_check.dart';
import '../../ui/mm_button.dart';
import '../circle/check_on_me.dart' show launcherProvider;
import 'licences_page.dart';

/// What MindMate is, how it treats your information, and how to reach us.
Future<void> showAboutMindMate(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const MmThemed(child: AboutMindMateSheet()),
  );
}

class AboutMindMateSheet extends ConsumerWidget {
  const AboutMindMateSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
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
                    const MmLogo(size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MindMate',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Version $appVersion',
                            style: TextStyle(fontSize: 13, color: c.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const _Point(
                  icon: Icons.spa_outlined,
                  title: 'A calm place for your mind',
                  body:
                      'Check in, notice your pattern, write things down, try '
                      'small practices and talk with Irene. MindMate is a '
                      'companion for everyday wellbeing for ages 13 and up. '
                      'It is not medical care and its screenings are not a '
                      'diagnosis.',
                ),
                const _Point(
                  icon: Icons.lock_outline_rounded,
                  title: 'Your information',
                  body:
                      'Your check-ins, writing and chats are saved to your '
                      'own account, and nobody else can open them. We do not '
                      'show ads or sell data. To answer you, Irene sends your '
                      'message to an AI service, without your name or email. '
                      'You can download or delete everything from Me, any '
                      'time.',
                ),
                const _Point(
                  icon: Icons.health_and_safety_outlined,
                  title: 'If you are in danger',
                  body:
                      'MindMate cannot call for help. In an emergency call '
                      '112. For someone to talk to, Tele-MANAS (14416) is '
                      'free and open all day.',
                ),
                const SizedBox(height: 4),
                _Row(
                  icon: Icons.mail_outline_rounded,
                  label: 'Send feedback or a question',
                  onTap: () async {
                    final ok = await ref.read(launcherProvider)(
                      Uri(
                        scheme: 'mailto',
                        path: supportEmail,
                        queryParameters: {'subject': 'MindMate $appVersion'},
                      ),
                    );
                    if (!ok) {
                      snack('No email app found', 'Write to $supportEmail.');
                    }
                  },
                ),
                const _UpdateRow(),
                _Row(
                  icon: Icons.description_outlined,
                  label: 'Open-source licences',
                  onTap:
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LicencesPage(),
                        ),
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
          Icon(icon, size: 22, color: c.accent),
          const SizedBox(width: 12),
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
                const SizedBox(height: 3),
                Text(
                  body,
                  style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
        child: Row(
          children: [
            Icon(icon, size: 20, color: c.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: c.faint),
          ],
        ),
      ),
    );
  }
}

/// "Check for updates": asks GitHub only when tapped.
class _UpdateRow extends ConsumerStatefulWidget {
  const _UpdateRow();

  @override
  ConsumerState<_UpdateRow> createState() => _UpdateRowState();
}

class _UpdateRowState extends ConsumerState<_UpdateRow> {
  bool _busy = false;

  /// The answer stays on the row until the next check, so it is still there
  /// when you look at it (a snack bar sits behind this sheet and fades fast).
  String? _status;
  bool _good = false;

  Future<void> _check() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = 'Checking…';
      _good = false;
    });
    final result = await ref.read(updateCheckerProvider).check();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case UpToDate(:final current):
        setState(() {
          _status = 'You are up to date. MindMate $current is the latest.';
          _good = true;
        });
      case UpdateUnknown():
        setState(() {
          _status = 'Could not check. Check your connection and try again.';
          _good = false;
        });
      case UpdateAvailable(:final version, :final url):
        setState(() {
          _status = 'MindMate $version is out.';
          _good = false;
        });
        await showAppDialog<void>(
          (dialogContext) => AlertDialog(
            title: Text('MindMate $version is out'),
            content: Text(
              'You have $appVersion. Download the new version from GitHub '
              'and open it to update. Your account and data stay as they are.',
            ),
            actionsAlignment: MainAxisAlignment.center,
            actionsOverflowDirection: VerticalDirection.down,
            actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            actions: [
              SizedBox(
                width: double.infinity,
                child: MmButton.primary(
                  label: 'Open the download page',
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    final ok = await ref.read(launcherProvider)(url);
                    if (!ok) snack('Could not open the page', url.toString());
                  },
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Not now'),
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return InkWell(
      key: const Key('check-updates'),
      onTap: _check,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
        child: Row(
          children: [
            Icon(Icons.system_update_alt_rounded, size: 20, color: c.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Check for updates',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  if (_status != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      _status!,
                      key: const Key('update-status'),
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: _good ? c.accent : c.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_busy)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(Icons.chevron_right, size: 20, color: c.faint),
          ],
        ),
      ),
    );
  }
}
