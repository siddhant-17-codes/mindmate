import 'package:flutter/material.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_logo.dart';
import '../../ui/mm_themed.dart';

/// Shared layout for the sign-in, sign-up and password screens.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.showBack = true,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          return Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: showBack,
              actions: const [ThemeSwitch(), SizedBox(width: 4)],
            ),
            body: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: MmBrand(size: 30),
                  ),
                  const SizedBox(height: 28),
                  Text(title, style: text.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: TextStyle(color: c.muted, fontSize: 15, height: 1.4),
                  ),
                  const SizedBox(height: 28),
                  ...children,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// An inline message under a form: an error, or a neutral note.
class FormMessage extends StatelessWidget {
  const FormMessage(this.message, {super.key, this.error = true});

  final String? message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final text = message;
    if (text == null) return const SizedBox.shrink();
    final c = MmColors.of(context);
    final color = error ? Theme.of(context).colorScheme.error : c.muted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            error ? Icons.error_outline : Icons.info_outline,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              key: const ValueKey('form-message'),
              style: TextStyle(color: color, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// "or" between the email form and the Google button.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          Expanded(child: Divider(color: c.line)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('or', style: TextStyle(color: c.faint)),
          ),
          Expanded(child: Divider(color: c.line)),
        ],
      ),
    );
  }
}

/// A line like "New here? Create an account".
class SwitchLink extends StatelessWidget {
  const SwitchLink({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(question, style: TextStyle(color: c.muted)),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(foregroundColor: c.accent),
            child: Text(
              action,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
