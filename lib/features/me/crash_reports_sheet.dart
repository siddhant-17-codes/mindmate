import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/mm_colors.dart';
import '../../services/crash_reporting.dart';
import '../../ui/mm_themed.dart';
import '../irene/about_irene_sheet.dart' show MoonSwitch;

/// Turn crash reports on or off, and say plainly what they hold.
Future<void> showCrashReportsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const MmThemed(child: CrashReportsSheet()),
  );
}

class CrashReportsSheet extends ConsumerWidget {
  const CrashReportsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final on = ref.watch(crashReportsEnabledProvider);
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
                      'Crash reports',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  MoonSwitch(
                    key: const Key('crash-switch'),
                    value: on,
                    onChanged:
                        (v) => ref.read(crashReportsEnabledProvider.notifier).set(v),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'If MindMate crashes, it can send a short technical report so '
                'the bug can be fixed: the error, your phone model, your '
                'Android version and the app version.',
                style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
              ),
              const SizedBox(height: 10),
              Text(
                'It never includes your name, your email, your check-ins, '
                'anything you wrote or anything you said to Irene. Turn it '
                'off any time.',
                style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
