import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_text_field.dart';
import '../../ui/notify.dart';
import '../auth/auth_actions.dart';
import '../auth/auth_validation.dart';
import '../auth/profile_actions.dart';

final Logger _logger = Logger();

/// The account changes a person can make from Me. A seam, so the dialogs can
/// be tested without Firebase.
abstract interface class AccountSettings {
  /// True for email-and-password accounts. Google accounts have no password
  /// here: Google manages it.
  bool get usesPassword;

  /// The email this account signs in with, if it has one.
  String? get email;

  /// Checks the password, then sends a verification link to [newEmail]. The
  /// email only changes once that link is opened. Returns a message to show,
  /// or null when the link was sent.
  Future<String?> changeEmail(String password, String newEmail);

  /// Checks the current password, then sets the new one. Returns a message to
  /// show, or null when it worked.
  Future<String?> changePassword(String current, String next);
}

final accountSettingsProvider = Provider<AccountSettings>(
  (ref) => FirebaseAccountSettings(),
);

class FirebaseAccountSettings implements AccountSettings {
  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  bool get usesPassword =>
      _user?.providerData.any((p) => p.providerId == 'password') ?? false;

  @override
  String? get email => _user?.email;

  @override
  Future<String?> changeEmail(String password, String newEmail) async {
    final user = _user;
    final current = user?.email;
    if (user == null || current == null) {
      return 'You are signed out. Sign in again.';
    }
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: current, password: password),
      );
      await user.verifyBeforeUpdateEmail(newEmail);
      return null;
    } on FirebaseAuthException catch (e) {
      _logger.e('Changing the email failed', error: e);
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
          return 'Your password did not match.';
        case 'email-already-in-use':
          return 'Another account already uses that email.';
        case 'invalid-email':
          return 'Enter a valid email.';
        case 'too-many-requests':
          return 'Too many attempts. Wait a few minutes and try again.';
        case 'network-request-failed':
          return 'No connection. Check your internet and try again.';
        default:
          return 'Could not send the link. Try again.';
      }
    } catch (e) {
      _logger.e('Changing the email failed', error: e);
      return 'Could not send the link. Try again.';
    }
  }

  @override
  Future<String?> changePassword(String current, String next) async {
    final user = _user;
    final email = user?.email;
    if (user == null || email == null) {
      return 'You are signed out. Sign in again.';
    }
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: current),
      );
      await user.updatePassword(next);
      return null;
    } on FirebaseAuthException catch (e) {
      _logger.e('Changing the password failed', error: e);
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
          return 'Your current password did not match.';
        case 'weak-password':
          return 'Choose a stronger password.';
        case 'too-many-requests':
          return 'Too many attempts. Wait a few minutes and try again.';
        case 'network-request-failed':
          return 'No connection. Check your internet and try again.';
        default:
          return 'Could not change your password. Try again.';
      }
    } catch (e) {
      _logger.e('Changing the password failed', error: e);
      return 'Could not change your password. Try again.';
    }
  }
}

/// What a new password has to satisfy, before it is sent anywhere.
String? checkNewPassword(String current, String next, String confirm) {
  if (current.isEmpty) return 'Enter your current password.';
  if (next.length < AuthValidation.minPasswordLength) {
    return 'Use at least ${AuthValidation.minPasswordLength} characters.';
  }
  if (next == current) return 'Pick a password you are not using now.';
  if (next != confirm) return 'The two new passwords are different.';
  return null;
}

/// What a new email has to satisfy, before it is sent anywhere.
String? checkNewEmail(
  String current,
  String next,
  String confirm,
  String password,
) {
  final invalid = AuthValidation.email(next);
  if (invalid != null) return invalid;
  if (next.trim().toLowerCase() == current.trim().toLowerCase()) {
    return 'That is already your email.';
  }
  if (next.trim().toLowerCase() != confirm.trim().toLowerCase()) {
    return 'The two emails are different.';
  }
  if (password.isEmpty) return 'Enter your current password.';
  return null;
}

/// "What should Irene call you?", from Me.
Future<void> showEditName(BuildContext context, String? current) {
  return showAppDialog<void>((_) => EditNameDialog(current: current));
}

class EditNameDialog extends ConsumerStatefulWidget {
  const EditNameDialog({super.key, this.current});

  final String? current;

  @override
  ConsumerState<EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends ConsumerState<EditNameDialog> {
  late final _name = TextEditingController(text: widget.current ?? '');
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final invalid = AuthValidation.displayName(_name.text);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final failed = await ref
        .read(profileActionsProvider)
        .saveName(_name.text.trim());
    if (!mounted) return;
    if (failed != null) {
      setState(() {
        _busy = false;
        _error = failed;
      });
      return;
    }
    Navigator.of(context).pop();
    snack('Name updated', 'You will now be greeted as ${_name.text.trim()}.');
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return AlertDialog(
      title: const Text('What should we call you?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MmTextField(
              label: 'Your name',
              hint: 'First name or nickname',
              controller: _name,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _busy ? null : _save(),
              onChanged: (_) => setState(() => _error = null),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Color(0xFFE5484D))),
            ],
            const SizedBox(height: 10),
            Text(
              'A nickname is fine. Only you and Irene see it.',
              style: TextStyle(fontSize: 13, color: c.faint),
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowDirection: VerticalDirection.down,
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      actions: [
        SizedBox(
          width: double.infinity,
          child: MmButton.primary(
            label: 'Save',
            busy: _busy,
            onPressed: _busy ? null : _save,
          ),
        ),
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

/// Change the password: current one, then the new one twice.
Future<void> showChangePassword(BuildContext context) {
  return showAppDialog<void>((_) => const ChangePasswordDialog());
}

class ChangePasswordDialog extends ConsumerStatefulWidget {
  const ChangePasswordDialog({super.key});

  @override
  ConsumerState<ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<ChangePasswordDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) return;
    setState(() => _busy = true);
    final failed = await ref.read(authActionsProvider).sendPasswordReset(email);
    if (!mounted) return;
    setState(() => _busy = false);
    if (failed != null) {
      setState(() => _error = failed);
      return;
    }
    Navigator.of(context).pop();
    snack('Reset link sent', 'Check $email for the link, then set a new password.');
  }

  Future<void> _save() async {
    final invalid = checkNewPassword(_current.text, _next.text, _confirm.text);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final failed = await ref
        .read(accountSettingsProvider)
        .changePassword(_current.text, _next.text);
    if (!mounted) return;
    if (failed != null) {
      setState(() {
        _busy = false;
        _error = failed;
      });
      return;
    }
    Navigator.of(context).pop();
    snack('Password changed', 'Use the new one next time you sign in.');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change your password'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MmTextField(
              label: 'Current password',
              controller: _current,
              password: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.password],
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 14),
            MmTextField(
              label: 'New password',
              hint: 'At least ${AuthValidation.minPasswordLength} characters',
              controller: _next,
              password: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 14),
            MmTextField(
              label: 'New password again',
              controller: _confirm,
              password: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _busy ? null : _save(),
              onChanged: (_) => setState(() => _error = null),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Color(0xFFE5484D))),
            ],
            const SizedBox(height: 4),
            TextButton(
              key: const Key('forgot-current-password'),
              onPressed: _busy ? null : _sendReset,
              child: const Text('Forgot your current password?'),
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowDirection: VerticalDirection.down,
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      actions: [
        SizedBox(
          width: double.infinity,
          child: MmButton.primary(
            label: 'Change password',
            busy: _busy,
            onPressed: _busy ? null : _save,
          ),
        ),
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

/// Change the email: the new address twice, and the password to prove it is
/// you. A link goes to the new address; nothing changes until it is opened.
Future<void> showChangeEmail(BuildContext context) {
  return showAppDialog<void>((_) => const ChangeEmailDialog());
}

class ChangeEmailDialog extends ConsumerStatefulWidget {
  const ChangeEmailDialog({super.key});

  @override
  ConsumerState<ChangeEmailDialog> createState() => _ChangeEmailDialogState();
}

class _ChangeEmailDialogState extends ConsumerState<ChangeEmailDialog> {
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;
  String? _sentTo;

  @override
  void dispose() {
    _next.dispose();
    _confirm.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final settings = ref.read(accountSettingsProvider);
    final invalid = checkNewEmail(
      settings.email ?? '',
      _next.text,
      _confirm.text,
      _password.text,
    );
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final failed = await settings.changeEmail(
      _password.text,
      _next.text.trim(),
    );
    if (!mounted) return;
    if (failed != null) {
      setState(() {
        _busy = false;
        _error = failed;
      });
      return;
    }
    setState(() {
      _busy = false;
      _sentTo = _next.text.trim();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final current = ref.watch(accountSettingsProvider).email;
    final sent = _sentTo;
    if (sent != null) {
      return AlertDialog(
        title: const Text('Check your new inbox'),
        content: Text(
          'We sent a link to $sent. Your email changes when you open it. '
          'Until then, keep signing in with ${current ?? 'your current email'}. '
          'After it changes you may be asked to sign in again with the new one.',
          style: TextStyle(height: 1.45, color: c.muted),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
        actions: [
          SizedBox(
            width: double.infinity,
            child: MmButton.primary(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      );
    }
    return AlertDialog(
      title: const Text('Change your email'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (current != null) ...[
              Text(
                'Now: $current',
                style: TextStyle(fontSize: 13.5, color: c.muted),
              ),
              const SizedBox(height: 14),
            ],
            MmTextField(
              label: 'New email',
              controller: _next,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 14),
            MmTextField(
              label: 'New email again',
              controller: _confirm,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 14),
            MmTextField(
              label: 'Current password',
              controller: _password,
              password: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _busy ? null : _send(),
              onChanged: (_) => setState(() => _error = null),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Color(0xFFE5484D))),
            ],
            const SizedBox(height: 12),
            Text(
              'We email a link to the new address, and nothing changes until '
              'you open it. You do not need your old inbox, only your '
              'password. If you may lose access to this email, export your '
              'data from Me first.',
              style: TextStyle(fontSize: 12.5, height: 1.45, color: c.faint),
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowDirection: VerticalDirection.down,
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      actions: [
        SizedBox(
          width: double.infinity,
          child: MmButton.primary(
            label: 'Send verification link',
            busy: _busy,
            onPressed: _busy ? null : _send,
          ),
        ),
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
