import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_info.dart';
import '../../app/theme/mm_colors.dart';
import '../../app/theme/theme_mode.dart';
import '../../screens/main/account_actions.dart';
import '../../services/firebase/firebase_auth.dart';
import '../../ui/irene_moon.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import '../../ui/notify.dart';
import '../../ui/sky_header.dart';
import '../../widgets/help_card.dart';
import '../checkin/checkin_store.dart';
import '../circle/check_on_me.dart';
import '../irene/about_irene_sheet.dart';
import '../reminders/reminder_sheet.dart';
import '../reminders/reminders.dart';
import 'about_mindmate_sheet.dart';
import '../../services/crash_reporting.dart';
import 'account_settings.dart';
import 'crash_reports_sheet.dart';
import '../shell/dock.dart';
import '../today/today_page.dart';

/// What the Me screen can do. The app uses the real account actions; tests
/// record the taps.
class MeActions {
  const MeActions({
    this.exportData = exportMyData,
    this.deleteAccount = deleteMyAccount,
    this.signOut = _signOut,
  });

  final Future<void> Function() exportData;
  final Future<void> Function() deleteAccount;
  final Future<void> Function() signOut;

  static Future<void> _signOut() async {
    await clearReminder();
    await FirebaseAuthentication().logOut();
  }
}

final meActionsProvider = Provider<MeActions>((ref) => const MeActions());

/// The signed-in email, if any.
final emailProvider = Provider<String?>(
  (ref) => FirebaseAuth.instance.currentUser?.email,
);

/// Me: who you are, help, appearance, your data and signing out.
class MePage extends ConsumerWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MmThemed(
      child: Builder(builder: (context) => _build(context, ref)),
    );
  }

  Widget _build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final name = ref.watch(firstNameProvider).valueOrNull;
    final email = ref.watch(emailProvider);
    final count = ref.watch(recentCheckinsProvider).valueOrNull?.length ?? 0;
    final mode = ref.watch(themeModeProvider);
    final actions = ref.watch(meActionsProvider);
    final reminder = ref.watch(reminderProvider);
    final initial = (name ?? email ?? '?').substring(0, 1).toUpperCase();

    Widget row(
      String label,
      IconData icon,
      VoidCallback onTap, {
      String? detail,
      Color? color,
      bool divider = true,
      Widget? leading,
    }) {
      return InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: divider ? Border(top: BorderSide(color: c.line)) : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              leading ?? Icon(icon, size: 20, color: color ?? c.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: color ?? c.text,
                  ),
                ),
              ),
              if (detail != null)
                Text(detail, style: TextStyle(fontSize: 12, color: c.muted)),
              Icon(Icons.chevron_right, size: 20, color: c.faint),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: Dock.height + 24),
        children: [
          SkyHeader(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
            child: InkWell(
              key: const Key('me-header'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => showEditName(context, name),
              child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.accent.withValues(alpha: 0.14),
                    border: Border.all(color: c.accent, width: 1.5),
                  ),
                  child: Text(
                    initial,
                    style: text.headlineSmall?.copyWith(fontSize: 24),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name ?? 'You',
                        style: text.headlineSmall?.copyWith(fontSize: 25),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        count == 0
                            ? 'No check-ins yet'
                            : '$count check-in${count == 1 ? '' : 's'} in '
                                'the last 3 months',
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                      if (email != null)
                        Text(
                          email,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: c.faint),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.edit_outlined, size: 18, color: c.faint),
              ],
            ),
            ),
          ),
          // The first card rises into the sky, as on Today.
          Transform.translate(
            offset: const Offset(0, -26),
            child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CheckOnMeCard(),
                const SizedBox(height: 16),
                const HelpCard(message: 'Help, any time', heading: true),
                const SizedBox(height: 20),
                MmCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Appearance',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            _Segments(
                              value: mode,
                              onChanged: (m) =>
                                  ref.read(themeModeProvider.notifier).set(m),
                            ),
                          ],
                        ),
                      ),
                      if (mode == ThemeMode.system)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Auto follows the clock: Day from 6 am to 6 pm, '
                              'Night after.',
                              style: TextStyle(fontSize: 12, color: c.faint),
                            ),
                          ),
                        ),
                      row(
                        'Daily reminder',
                        reminder.enabled
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_none,
                        () => showReminderSheet(context),
                        detail:
                            reminder.enabled
                                ? reminderTimeLabel(reminder.minutes)
                                : 'Off',
                      ),
                      row(
                        'Edit name',
                        Icons.badge_outlined,
                        () => showEditName(context, name),
                      ),
                      row(
                        'Change email',
                        Icons.alternate_email_rounded,
                        () {
                          if (ref.read(accountSettingsProvider).usesPassword) {
                            showChangeEmail(context);
                          } else {
                            snack(
                              'Managed by Google',
                              'You sign in with Google, so your email comes '
                                  'from your Google account.',
                            );
                          }
                        },
                      ),
                      row(
                        'Change password',
                        Icons.key_outlined,
                        () {
                          if (ref.read(accountSettingsProvider).usesPassword) {
                            showChangePassword(context);
                          } else {
                            snack(
                              'Managed by Google',
                              'You sign in with Google, so change your '
                                  'password in your Google account.',
                            );
                          }
                        },
                      ),
                      row(
                        'About Irene',
                        Icons.nightlight_outlined,
                        () => showAboutIrene(context),
                        leading: const SizedBox(
                          width: 20,
                          height: 20,
                          child: OverflowBox(
                            maxWidth: 40,
                            maxHeight: 40,
                            child: IreneMoon(size: 40),
                          ),
                        ),
                      ),
                      row(
                        'About MindMate',
                        Icons.info_outline,
                        () => showAboutMindMate(context),
                        detail: 'v$appVersion',
                      ),
                      row(
                        'Crash reports',
                        Icons.bug_report_outlined,
                        () => showCrashReportsSheet(context),
                        detail:
                            ref.watch(crashReportsEnabledProvider)
                                ? 'On'
                                : 'Off',
                      ),
                      row(
                        'Export my data',
                        Icons.download_outlined,
                        actions.exportData,
                        detail: 'JSON file',
                      ),
                      row(
                        'Delete my account',
                        Icons.delete_outline,
                        actions.deleteAccount,
                        color: const Color(0xFFE5484D),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                MmCard(
                  padding: EdgeInsets.zero,
                  child: row(
                    'Sign out',
                    Icons.logout,
                    actions.signOut,
                    divider: false,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'MindMate · Irene is an AI, not a person.\n'
                  'Screenings are not a diagnosis.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: c.faint, height: 1.5),
                ),
              ],
            ),
          ),
          ),
        ],
      ),
    );
  }
}

/// Auto / Day / Night.
class _Segments extends StatelessWidget {
  const _Segments({required this.value, required this.onChanged});

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    const options = [
      (ThemeMode.system, 'Auto'),
      (ThemeMode.light, 'Day'),
      (ThemeMode.dark, 'Night'),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surface2,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (mode, label) in options)
            Semantics(
              selected: value == mode,
              button: true,
              child: GestureDetector(
                onTap: () => onChanged(mode),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: value == mode ? c.button : Colors.transparent,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: value == mode ? c.onButton : c.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
