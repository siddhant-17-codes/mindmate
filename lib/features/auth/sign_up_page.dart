import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/nav.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_text_field.dart';
import 'auth_actions.dart';
import 'auth_scaffold.dart';
import 'auth_validation.dart';

class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _googleBusy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final invalid = AuthValidation.signUp(
      _email.text,
      _password.text,
      _confirm.text,
    );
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
        .createAccount(_email.text, _password.text);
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
      title: 'Create your account',
      subtitle: 'Your check-ins and screenings stay private to your account.',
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
          hint: 'At least ${AuthValidation.minPasswordLength} characters',
          password: true,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
        ),
        const SizedBox(height: 16),
        MmTextField(
          label: 'Confirm password',
          controller: _confirm,
          password: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => working ? null : _create(),
        ),
        const SizedBox(height: 24),
        FormMessage(_error),
        MmButton.primary(
          label: 'Create account',
          busy: _busy,
          onPressed: _googleBusy ? null : _create,
        ),
        const OrDivider(),
        MmButton.google(busy: _googleBusy, onPressed: _busy ? null : _google),
        SwitchLink(
          question: 'Already have an account?',
          action: 'Sign in',
          onTap: () => Nav.replace('/log-in'),
        ),
      ],
    );
  }
}
