import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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

/// The icon for each way of sending: the WhatsApp logo (in one colour, like
/// the Google button) and a plain SMS bubble.
IconData channelIcon(CircleChannel c) =>
    c == CircleChannel.whatsapp ? FontAwesomeIcons.whatsapp : Icons.sms_outlined;

const _explain =
    'Ask someone you trust to reach out. You send the message from your '
    'phone; MindMate never contacts anyone by itself.';

/// A round initial, used for people in the circle.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.initial,
    this.size = 48,
    this.selected = false,
  });

  final String initial;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.accent.withValues(alpha: 0.16) : c.surface2,
        border: Border.all(
          color: selected ? c.accent : Colors.transparent,
          width: 2,
        ),
      ),
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.36,
          height: 1,
          fontWeight: FontWeight.w800,
          color: c.text,
        ),
      ),
    );
  }
}

/// The "Check on me" card on Me: the people, and Add.
class CheckOnMeCard extends ConsumerWidget {
  const CheckOnMeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final people = ref.watch(circleProvider).valueOrNull ?? const [];
    Widget slot({
      required String label,
      required Widget avatar,
      required VoidCallback onTap,
      required String semantics,
      Color? labelColor,
    }) => Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 64,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              avatar,
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: labelColor ?? c.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );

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
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final p in people)
                slot(
                  label: p.name,
                  semantics: 'Message ${p.name}',
                  avatar: PersonAvatar(initial: p.initial),
                  onTap: () => showCheckOnMe(context, ref, person: p),
                ),
              if (people.length < circleMax)
                slot(
                  label: 'Add',
                  semantics: 'Add someone',
                  labelColor: c.muted,
                  avatar: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: c.faint, width: 1.5),
                    ),
                    child: Icon(Icons.add, color: c.muted, size: 24),
                  ),
                  onTap: () => showPersonEditor(context, ref),
                ),
            ],
          ),
        ],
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
  String? _chosenId;
  int? _template;
  bool _own = false;
  final _message = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    final p = widget.person;
    if (p != null) _pick(p, notify: false);
  }

  @override
  void dispose() {
    _message.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Starts from the person's last message if it was their own words,
  /// otherwise from the first template.
  void _pick(CirclePerson p, {bool notify = true}) {
    final templates = circleTemplates(p.name);
    final i = templates.indexOf(p.message);
    final own = i < 0 && p.message != defaultCircleMessage;
    void apply() {
      _chosenId = p.id;
      _own = own;
      _template = own ? null : (i < 0 ? 0 : i);
      _message.text = own ? p.message : templates[_template!];
    }

    notify ? setState(apply) : apply();
  }

  Future<void> _send(CirclePerson p, CircleChannel channel) async {
    final text = _message.text.trim().isEmpty
        ? circleTemplates(p.name).first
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
    // Remember the words for next time.
    if (text != p.message) {
      ref
          .read(circleStoreProvider)
          .update(
            CirclePerson(
              id: p.id,
              name: p.name,
              phone: p.phone,
              channel: p.channel,
              message: text,
            ),
          )
          .ignore();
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
    final matches = people.where((p) => p.id == _chosenId).toList();
    var person = matches.isEmpty ? null : matches.first;
    if (person == null && people.length == 1) {
      person = people.first;
      final only = person;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _chosenId != only.id) _pick(only);
      });
    }
    final fromMe = widget.person != null;
    final chosen = person;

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
            if (fromMe && chosen != null)
              _PersonHeader(
                person: chosen,
                onEdit: () => showPersonEditor(context, ref, existing: chosen),
              )
            else ...[
              Text('Check on me', style: text.headlineSmall),
              const SizedBox(height: 6),
              Text(
                _explain,
                style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
              ),
            ],
            const SizedBox(height: 18),
            if (people.isEmpty) ...[
              Text(
                'Add someone first: a friend, a sibling, a parent.',
                style: TextStyle(color: c.text, height: 1.5),
              ),
              const SizedBox(height: 14),
              // Opens on top; once saved, the person appears here.
              MmButton.primary(
                label: 'Add someone',
                onPressed: () => showPersonEditor(context, ref),
              ),
            ] else ...[
              if (!fromMe && people.length > 1) ...[
                const _Label('Send to'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    for (final p in people)
                      Semantics(
                        button: true,
                        selected: p.id == chosen?.id,
                        label: p.name,
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: () => _pick(p),
                          child: SizedBox(
                            width: 60,
                            child: Column(
                              children: [
                                PersonAvatar(
                                  initial: p.initial,
                                  selected: p.id == chosen?.id,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
              if (chosen == null)
                Text('Choose who to send it to.', style: text.bodySmall)
              else
                ..._compose(chosen),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _compose(CirclePerson person) {
    final templates = circleTemplates(person.name);
    final other = person.channel == CircleChannel.whatsapp
        ? CircleChannel.sms
        : CircleChannel.whatsapp;
    return [
      const _Label('Choose a message'),
      const SizedBox(height: 10),
      for (var i = 0; i < templates.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _Option(
            text: templates[i],
            selected: _template == i,
            onTap: () => setState(() {
              _own = false;
              _template = i;
              _message.text = templates[i];
            }),
          ),
        ),
      _Option(
        text: 'Write my own',
        icon: Icons.edit_outlined,
        selected: _own,
        onTap: () {
          setState(() {
            _own = true;
            _template = null;
            _message.clear();
          });
          _focus.requestFocus();
        },
      ),
      const SizedBox(height: 18),
      Text.rich(
        TextSpan(
          text: 'Your message ',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          children: [
            TextSpan(
              text: '(you can change it)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: MmColors.of(context).muted,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _message,
        focusNode: _focus,
        minLines: 2,
        maxLines: 5,
        maxLength: circleMessageMax,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (v) {
          final i = templates.indexOf(v);
          final t = i < 0 ? null : i;
          if (t != _template || _own != (t == null)) {
            setState(() {
              _template = t;
              _own = t == null;
            });
          }
        },
        decoration: InputDecoration(
          hintText: 'Write it in your own words',
          suffixIcon: Icon(
            Icons.edit_outlined,
            size: 20,
            color: MmColors.of(context).faint,
          ),
        ),
      ),
      const SizedBox(height: 6),
      MmButton.primary(
        label: person.channel == CircleChannel.whatsapp
            ? 'Send on WhatsApp'
            : 'Send by SMS',
        icon: channelIcon(person.channel),
        onPressed: () => _send(person, person.channel),
      ),
      const SizedBox(height: 10),
      MmButton.secondary(
        label: other == CircleChannel.sms
            ? 'Send by SMS instead'
            : 'Send on WhatsApp instead',
        icon: channelIcon(other),
        onPressed: () => _send(person, other),
      ),
    ];
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  );
}

/// A selectable row: a message template or a channel.
class _Option extends StatelessWidget {
  const _Option({
    required this.text,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final radius = BorderRadius.circular(16);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.accent.withValues(alpha: 0.14) : c.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? c.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: selected ? c.accent : c.muted),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: c.text,
                      fontWeight: icon != null
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
                // Channel options are short; their border shows the choice.
                if (icon == null) ...[
                  const SizedBox(width: 8),
                  Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    size: 20,
                    color: selected ? c.accent : c.faint,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar, name, masked number and how messages go, with Edit.
class _PersonHeader extends StatelessWidget {
  const _PersonHeader({required this.person, required this.onEdit});

  final CirclePerson person;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        PersonAvatar(initial: person.initial, size: 52),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(person.name, style: text.headlineSmall),
              const SizedBox(height: 2),
              Text(
                maskPhone(person.phone),
                style: TextStyle(fontSize: 13, color: c.muted),
              ),
              Text(
                'Messages go by ${person.channel.label}',
                style: TextStyle(fontSize: 12, color: c.faint),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: onEdit,
          icon: Icon(Icons.edit_outlined, size: 18, color: c.accent),
          label: Text(
            'Edit',
            style: TextStyle(color: c.accent, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Adds someone to the circle, or edits [existing] (name, number, how to
/// send) and lets them be removed.
Future<void> showPersonEditor(
  BuildContext context,
  WidgetRef ref, {
  CirclePerson? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _EditSheet(existing: existing),
  );
}

class _EditSheet extends ConsumerStatefulWidget {
  const _EditSheet({this.existing});

  final CirclePerson? existing;

  @override
  ConsumerState<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends ConsumerState<_EditSheet> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late CircleChannel _channel;
  String? _nameError;
  String? _phoneError;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _phone = TextEditingController(
      text: e == null ? '' : editablePhone(e.phone),
    );
    _channel = e?.channel ?? CircleChannel.whatsapp;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final phone = normalizePhone(_phone.text);
    setState(() {
      _nameError = name.isEmpty ? 'Add a name.' : null;
      _phoneError = phone == null
          ? 'Use a 10-digit mobile number, or + and the country code.'
          : null;
      _error = null;
    });
    if (name.isEmpty || phone == null) return;
    setState(() => _saving = true);
    final e = widget.existing;
    final store = ref.read(circleStoreProvider);
    try {
      if (e == null) {
        await store.add(
          CirclePerson(
            id: '',
            name: name,
            phone: phone,
            channel: _channel,
            message: circleTemplates(name).first,
          ),
        );
      } else {
        // A template follows the new name; the person's own words stay.
        final old = circleTemplates(e.name).indexOf(e.message);
        await store.update(
          CirclePerson(
            id: e.id,
            name: name,
            phone: phone,
            channel: _channel,
            message: old < 0 ? e.message : circleTemplates(name)[old],
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save. Try again in a moment.';
      });
    }
  }

  Future<void> _remove() async {
    final e = widget.existing!;
    await ref.read(circleStoreProvider).remove(e.id);
    if (!mounted) return;
    // Close this sheet and the person's sheet under it.
    final nav = Navigator.of(context);
    nav.pop();
    nav.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final e = widget.existing;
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
            Text(
              e != null ? 'Edit ${e.name}' : 'Add someone you trust',
              style: text.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Only their name and number are saved, in your account. They '
              'are not told anything until you send a message.',
              style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: 'Name',
                hintText: 'Their name or a nickname',
                counterText: '',
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Mobile number',
                hintText: '98765 43210',
                helperText: 'Outside India? Start with + and the country code.',
                helperStyle: TextStyle(color: c.faint),
                helperMaxLines: 2,
                errorText: _phoneError,
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 18),
            const _Label('Send messages on'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _Option(
                    text: 'WhatsApp',
                    icon: channelIcon(CircleChannel.whatsapp),
                    selected: _channel == CircleChannel.whatsapp,
                    onTap: () =>
                        setState(() => _channel = CircleChannel.whatsapp),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Option(
                    text: 'SMS',
                    icon: channelIcon(CircleChannel.sms),
                    selected: _channel == CircleChannel.sms,
                    onTap: () => setState(() => _channel = CircleChannel.sms),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 22),
            MmButton.primary(
              label: e != null ? 'Save changes' : 'Save',
              busy: _saving,
              onPressed: _save,
            ),
            if (e != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _remove,
                child: Text(
                  'Remove ${e.name}',
                  style: const TextStyle(
                    color: Color(0xFFE5484D),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
