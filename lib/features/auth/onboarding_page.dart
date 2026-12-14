import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/nav.dart';
import '../../app/theme/mm_colors.dart';
import '../../services/local_data.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_text_field.dart';
import 'auth_scaffold.dart';
import 'auth_validation.dart';
import 'profile_actions.dart';

/// The one screen between a new account and the app: what to call the
/// person, and that they are old enough to use MindMate.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _name = TextEditingController();
  bool _old = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    ref.read(profileActionsProvider).suggestedName().then((value) {
      if (mounted && value != null && _name.text.isEmpty) _name.text = value;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final invalid = AuthValidation.displayName(_name.text);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    if (!_old) {
      setState(() => _error = 'MindMate is for people aged 13 and over.');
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
    await markVisitedNow();
    Nav.clearTo('/home-page');
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Welcome to MindMate',
      subtitle:
          'What should we call you? Your first name or a nickname, '
          'whatever feels comfortable. You can change it later.',
      children: [
        Builder(builder: _form),
      ],
    );
  }

  Widget _form(BuildContext context) {
    // Read here, under the screen's own theme, so Day and Night both show.
    final c = MmColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MmTextField(
          label: 'Your name',
          hint: 'First name or nickname',
          controller: _name,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.givenName],
          onSubmitted: (_) => _continue(),
        ),
        const SizedBox(height: 20),
        InkWell(
          key: const Key('onboarding-age'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _old = !_old),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Checkbox(
                  value: _old,
                  activeColor: c.accent,
                  onChanged: (v) => setState(() => _old = v ?? false),
                ),
                Expanded(
                  child: Text(
                    'I am 13 or older',
                    style: TextStyle(color: c.text, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FormMessage(_error),
        MmButton.primary(
          key: const Key('onboarding-continue'),
          label: 'Continue',
          busy: _busy,
          onPressed: _busy ? null : _continue,
        ),
        const SizedBox(height: 16),
        Text(
          'MindMate is a wellbeing companion, not a medical service. '
          'It never replaces a doctor or a counsellor.',
          style: TextStyle(color: c.faint, fontSize: 13, height: 1.4),
        ),
      ],
    );
  }
}
