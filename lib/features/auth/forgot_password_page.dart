import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/nav.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_text_field.dart';
import 'auth_actions.dart';
import 'auth_scaffold.dart';
import 'auth_validation.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _email = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final invalid = AuthValidation.email(_email.text);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(authActionsProvider)
        .sendPasswordReset(_email.text);
    if (!mounted) return;
    if (error == null) {
      Nav.replace('/reset-password');
      return;
    }
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Reset your password',
      subtitle: "Enter your account's email and we'll send you a reset link.",
      children: [
        MmTextField(
          label: 'Email',
          controller: _email,
          hint: 'you@example.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          onSubmitted: (_) => _busy ? null : _send(),
        ),
        const SizedBox(height: 24),
        FormMessage(_error),
        MmButton.primary(label: 'Send reset link', busy: _busy, onPressed: _send),
      ],
    );
  }
}

/// Shown after the reset email is sent.
class ResetLinkSentPage extends StatelessWidget {
  const ResetLinkSentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Check your email',
      subtitle:
          'If an account uses that address, a reset link is on its way. '
          'Look in your spam folder too.',
      children: [
        MmButton.primary(
          label: 'Back to sign in',
          onPressed: () {
            final navigator = Navigator.of(context);
            if (navigator.canPop()) {
              navigator.pop();
            } else {
              Nav.clearTo('/log-in');
            }
          },
        ),
      ],
    );
  }
}
