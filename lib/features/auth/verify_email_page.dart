import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../services/firebase/firebase_auth.dart';
import '../../utils/error_text.dart';
import '../../ui/mm_button.dart';
import 'auth_scaffold.dart';

/// Waits for the person to confirm their email, checking every 3 seconds.
class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  bool _verified = false;
  bool _canResend = true;
  String? _message;
  bool _messageIsError = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _verified = FirebaseAuth.instance.currentUser?.emailVerified ?? false;
    if (!_verified) {
      // Sign-up already sent the first email; "Resend email" sends another.
      _timer = Timer.periodic(const Duration(seconds: 3), (_) => _check());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    // The person can sign out or leave while reload() is in flight.
    await FirebaseAuth.instance.currentUser?.reload();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !mounted || !user.emailVerified) return;
    _timer?.cancel();
    try {
      // The server reads this from the sign-in token: refresh it now.
      await user.getIdToken(true);
    } catch (_) {}
    if (mounted) setState(() => _verified = true);
  }

  Future<void> _resend() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _canResend = false);
    try {
      await user.sendEmailVerification();
      _show('A new link is on its way.', error: false);
    } catch (e) {
      _show(friendlyError(e), error: true);
    }
    await Future<void>.delayed(const Duration(seconds: 30));
    if (mounted) setState(() => _canResend = true);
  }

  void _show(String text, {required bool error}) {
    if (!mounted) return;
    setState(() {
      _message = text;
      _messageIsError = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email;
    return AuthScaffold(
      showBack: false,
      title: _verified ? 'Email confirmed' : 'Check your email',
      subtitle: _verified
          ? 'Thanks. You can carry on now.'
          : 'We sent a confirmation link${email == null ? '' : ' to $email'}. '
                'Open it, then come back here. Look in your spam folder too.',
      children: [
        FormMessage(_message, error: _messageIsError),
        if (_verified)
          MmButton.primary(
            label: 'Continue',
            onPressed: () => AuthController.to.routeSignedInUser(),
          )
        else ...[
          MmButton.primary(
            label: 'I have confirmed it',
            icon: Icons.refresh,
            onPressed: _check,
          ),
          const SizedBox(height: 12),
          MmButton.secondary(
            label: _canResend ? 'Resend email' : 'Email sent',
            onPressed: _canResend ? _resend : null,
          ),
        ],
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: () {
              _timer?.cancel();
              FirebaseAuthentication().logOut();
            },
            child: const Text('Wrong email? Sign out'),
          ),
        ),
      ],
    );
  }
}
