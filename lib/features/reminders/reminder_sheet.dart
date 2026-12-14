import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_themed.dart';
import '../../ui/notify.dart';
import '../irene/about_irene_sheet.dart' show MoonSwitch;
import 'reminders.dart';

/// Turn the daily check-in reminder on or off, and choose its time.
Future<void> showReminderSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const MmThemed(child: ReminderSheet()),
  );
}

class ReminderSheet extends ConsumerWidget {
  const ReminderSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final settings = ref.watch(reminderProvider);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).bottomSheetTheme.backgroundColor ?? c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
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
                  Expanded(
                    child: Text(
                      'Daily reminder',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  MoonSwitch(
                    key: const Key('reminder-switch'),
                    value: settings.enabled,
                    onChanged: (on) async {
                      final ok = await ref
                          .read(reminderProvider.notifier)
                          .setEnabled(on);
                      if (!ok) {
                        snack(
                          'Notifications are off',
                          'Allow notifications for MindMate in your phone '
                              'settings, then try again.',
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'One quiet nudge a day to check in. It never shows your '
                'mood or anything you wrote, and it skips a day you have '
                'already checked in. Turn it off any time.',
                style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
              ),
              const SizedBox(height: 16),
              InkWell(
                key: const Key('reminder-time'),
                borderRadius: BorderRadius.circular(16),
                onTap:
                    settings.enabled
                        ? () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: settings.time,
                            helpText: 'Remind me at',
                          );
                          if (picked != null) {
                            ref
                                .read(reminderProvider.notifier)
                                .setTime(picked.hour * 60 + picked.minute);
                          }
                        }
                        : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface2,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.line),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.schedule, size: 20, color: c.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Time',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: settings.enabled ? c.text : c.faint,
                          ),
                        ),
                      ),
                      Text(
                        reminderTimeLabel(settings.minutes),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: settings.enabled ? c.text : c.faint,
                        ),
                      ),
                    ],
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
