import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_card.dart';
import '../pattern/pattern_data.dart';

/// Opens a link outside the app. Tests replace it.
final launcherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

const _explain =
    'Ask someone you trust to reach out. You send the message from your '
    'phone; MindMate never contacts anyone by itself.';

/// The "Check on me" card on Me: the people, and Add.
class CheckOnMeCard extends ConsumerWidget {
  const CheckOnMeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final people = ref.watch(circleProvider).valueOrNull ?? const [];
    return MmCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Check on me', style: text.headlineSmall?.copyWith(fontSize: 21)),
          const SizedBox(height: 4),
          Text(
            _explain,
            style: TextStyle(fontSize: 13, height: 1.5, color: c.muted),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              for (final p in people)
                _Avatar(
                  label: p.name,
                  initial: p.initial,
                  onTap: () => showCheckOnMe(context, ref, person: p),
                ),
              if (people.length < circleMax)
                _Avatar(
                  label: 'Add',
                  initial: '+',
                  outlined: true,
                  onTap: () => showAddPerson(context, ref),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.label,
    required this.initial,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final String initial;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Semantics(
      button: true,
      label: outlined ? 'Add someone' : label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 60,
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: outlined ? null : c.surface2,
                  border: outlined ? Border.all(color: c.faint, width: 1.5) : null,
                ),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: outlined ? 22 : 17,
                    fontWeight: outlined ? FontWeight.w400 : FontWeight.w800,
                    color: outlined ? c.muted : c.text,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: outlined ? c.muted : c.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sheet that sends the message. Opened from Me (with [person]) or from
/// an Early Signal (with [signalId], so the response is saved).
Future<void> showCheckOnMe(
  BuildContext context,
  WidgetRef ref, {
  CirclePerson? person,
  String? signalId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _SendSheet(person: person, signalId: signalId),
  );
}

class _SendSheet extends ConsumerStatefulWidget {
  const _SendSheet({this.person, this.signalId});

  final CirclePerson? person;
  final String? signalId;

  @override
  ConsumerState<_SendSheet> createState() => _SendSheetState();
}

class _SendSheetState extends ConsumerState<_SendSheet> {
  String? _chosen;
  final _message = TextEditingController();

  @override
  void initState() {
    super.initState();
    _chosen = widget.person?.id;
    _message.text = widget.person?.message ?? defaultCircleMessage;
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send(CirclePerson p, CircleChannel channel) async {
    final text = _message.text.trim().isEmpty
        ? defaultCircleMessage
        : _message.text.trim();
    final uri = channel == CircleChannel.whatsapp
        ? whatsappUri(p.phone, text)
        : smsUri(p.phone, text);
    final ok = await ref.read(launcherProvider)(uri);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open ${channel.label}.')),
      );
      return;
    }
    final id = widget.signalId;
    if (id != null) {
      ref.read(signalStoreProvider).respond(id, 'messaged_circle').ignore();
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final people = ref.watch(circleProvider).valueOrNull ?? const [];
    final chosen = people.where((p) => p.id == _chosen).toList();
    final person = chosen.isEmpty
        ? (people.length == 1 ? people.first : null)
        : chosen.first;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Check on me', style: text.headlineSmall),
            const SizedBox(height: 6),
            Text(
              _explain,
              style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
            ),
            const SizedBox(height: 16),
            if (people.isEmpty) ...[
              Text(
                'Add someone first: a friend, a sibling, a parent.',
                style: TextStyle(color: c.text),
              ),
              const SizedBox(height: 14),
              MmButton.primary(
                label: 'Add someone',
                // Opens on top; once saved, the person appears here.
                onPressed: () => showAddPerson(context, ref),
              ),
            ] else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in people)
                    ChoiceChip(
                      label: Text(p.name),
                      selected: person?.id == p.id,
                      onSelected: (_) => setState(() {
                        _chosen = p.id;
                        _message.text = p.message;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _message,
                minLines: 2,
                maxLines: 4,
                maxLength: circleMessageMax,
                decoration: const InputDecoration(labelText: 'Message'),
              ),
              const SizedBox(height: 8),
              if (person == null)
                Text('Choose who to send it to.', style: text.bodySmall)
              else ...[
                MmButton.primary(
                  label: person.channel == CircleChannel.whatsapp
                      ? 'Send on WhatsApp'
                      : 'Send by SMS',
                  onPressed: () => _send(person, person.channel),
                ),
                const SizedBox(height: 10),
                MmButton.secondary(
                  label: person.channel == CircleChannel.whatsapp
                      ? 'Send by SMS instead'
                      : 'Send on WhatsApp instead',
                  onPressed: () => _send(
                    person,
                    person.channel == CircleChannel.whatsapp
                        ? CircleChannel.sms
                        : CircleChannel.whatsapp,
                  ),
                ),
                if (widget.person != null) ...[
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () async {
                      await ref.read(circleStoreProvider).remove(person.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: Text(
                      'Remove ${person.name}',
                      style: const TextStyle(color: Color(0xFFE5484D)),
                    ),
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// The sheet that adds someone to the circle.
Future<void> showAddPerson(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const _AddSheet(),
  );
}

class _AddSheet extends ConsumerStatefulWidget {
  const _AddSheet();

  @override
  ConsumerState<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends ConsumerState<_AddSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  CircleChannel _channel = CircleChannel.whatsapp;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final phone = normalizePhone(_phone.text);
    if (name.isEmpty) {
      setState(() => _error = 'Add a name.');
      return;
    }
    if (phone == null) {
      setState(
        () => _error =
            'Check the number: a 10-digit mobile, or + and the country code.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(circleStoreProvider)
          .add(
            CirclePerson(id: '', name: name, phone: phone, channel: _channel),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save. Try again in a moment.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add someone you trust', style: text.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Only their name and number are saved, in your account. They '
              'are not told anything until you send a message.',
              style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Name',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Mobile number'),
            ),
            const SizedBox(height: 14),
            SegmentedButton<CircleChannel>(
              segments: const [
                ButtonSegment(
                  value: CircleChannel.whatsapp,
                  label: Text('WhatsApp'),
                ),
                ButtonSegment(value: CircleChannel.sms, label: Text('SMS')),
              ],
              selected: {_channel},
              onSelectionChanged: (s) => setState(() => _channel = s.first),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 18),
            MmButton.primary(label: 'Save', busy: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
