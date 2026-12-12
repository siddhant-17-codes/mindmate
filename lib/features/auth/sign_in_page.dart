import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/nav.dart';
import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_text_field.dart';
import 'auth_actions.dart';
import 'auth_scaffold.dart';
import 'auth_validation.dart';

class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _googleBusy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final invalid = AuthValidation.signIn(_email.text, _password.text);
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
        .signIn(_email.text, _password.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  Future<void> _google() async {
    setState(() {
      _googleBusy = true;
      _error = null;
    });
    final error = await ref.read(authActionsProvider).signInWithGoogle();
    if (!mounted) return;
    setState(() {
      _googleBusy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final working = _busy || _googleBusy;
    return AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Sign in to pick up where you left off.',
      children: [
        MmTextField(
          label: 'Email',
          controller: _email,
          hint: 'you@example.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
        ),
        const SizedBox(height: 16),
        MmTextField(
          label: 'Password',
          controller: _password,
          password: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => working ? null : _signIn(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: working ? null : () => Nav.push('/forgot-password'),
            style: TextButton.styleFrom(
              foregroundColor: MmColors.of(context).accent,
            ),
            child: const Text('Forgot password?'),
          ),
        ),
        const SizedBox(height: 8),
        FormMessage(_error),
        MmButton.primary(
          label: 'Sign in',
          busy: _busy,
          onPressed: _googleBusy ? null : _signIn,
        ),
        const OrDivider(),
        MmButton.google(busy: _googleBusy, onPressed: _busy ? null : _google),
        SwitchLink(
          question: 'New to MindMate?',
          action: 'Create an account',
          onTap: () => Nav.replace('/sign-up'),
        ),
      ],
    );
  }
}
