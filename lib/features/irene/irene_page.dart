import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../services/api/companion_api.dart';
import '../../ui/irene_moon.dart';
import '../../ui/mm_themed.dart';
import '../../widgets/help_card.dart';
import '../checkin/checkin_store.dart';
import 'about_irene_sheet.dart';
import 'irene_chat.dart';
import 'irene_settings.dart';

/// Makes the API client; tests swap in a scripted one.
final companionApiProvider = Provider<CompanionApi Function()>(
  (ref) => CompanionApi.new,
);

/// Where messages are saved; tests use [NoChatSaver].
final chatSaverProvider = Provider<ChatSaver Function()>(
  (ref) => FirestoreChatSaver.new,
);

/// The conversation with Irene. Opened from the dock, from Today, or from a
/// page in Write it down with that page as [topic].
class IrenePage extends ConsumerStatefulWidget {
  const IrenePage({super.key, this.topic});

  final IreneTopic? topic;

  @override
  ConsumerState<IrenePage> createState() => _IrenePageState();
}

class _IrenePageState extends ConsumerState<IrenePage> {
  late final IreneChat _chat;
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _chat = IreneChat(
      api: ref.read(companionApiProvider)(),
      rules: ref.read(safetyRulesProvider.future),
      bank: ref.read(steadyBankProvider.future),
      saver: ref.read(chatSaverProvider)(),
      topic: widget.topic,
      summary: () => ref.read(ireneContextProvider),
    )..addListener(_toBottom);
  }

  @override
  void dispose() {
    _chat.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? text]) async {
    final raw = text ?? _input.text;
    if (raw.trim().isEmpty || _chat.busy) return;
    if (raw.trim().length > IreneChat.maxChars) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keep a message under 2,000 characters.'),
        ),
      );
      return;
    }
    _input.clear();
    await _chat.send(raw);
  }

  @override
  Widget build(BuildContext context) {
    // Keep the bank and the context warm while the chat is open.
    ref.watch(steadyBankProvider);
    ref.watch(ireneContextProvider);
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          return Scaffold(
            backgroundColor: c.ground,
            appBar: _bar(context, c),
            body: SafeArea(
              top: false,
              child: ListenableBuilder(
                listenable: _chat,
                builder: (context, _) => Column(
                  children: [
                    if (widget.topic != null) _TopicChip(topic: widget.topic!),
                    if (_chat.crisis)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: HelpCard(
                          key: const Key('irene-help'),
                          line: _chat.help ?? HelpLine.teleManas,
                        ),
                      ),
                    Expanded(
                      child: _chat.messages.isEmpty
                          ? _Intro(
                              onStarter: _send,
                              hasTopic: widget.topic != null,
                            )
                          : ListView.builder(
                              controller: _scroll,
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                12,
                              ),
                              itemCount: _chat.messages.length,
                              itemBuilder: (_, i) =>
                                  _Bubble(message: _chat.messages[i]),
                            ),
                    ),
                    _Composer(
                      controller: _input,
                      busy: _chat.busy,
                      onSend: _send,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _bar(BuildContext context, MmColors c) {
    return AppBar(
      backgroundColor: c.ground,
      surfaceTintColor: Colors.transparent,
      foregroundColor: c.text,
      elevation: 0,
      titleSpacing: 0,
      title: Row(
        children: [
          ListenableBuilder(
            listenable: _chat,
            builder: (_, _) => IreneMoon(size: 34, listening: _chat.busy),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Irene',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
              Text(
                'AI companion, not a person',
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          key: const Key('irene-about'),
          tooltip: 'About Irene',
          icon: const Icon(Icons.info_outline_rounded),
          onPressed: () => showAboutIrene(context),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

/// The page this conversation is about, shown under the bar.
class _TopicChip extends StatelessWidget {
  const _TopicChip({required this.topic});

  final IreneTopic topic;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final first = topic.text.trim().split('\n').first;
    final label = topic.title.trim().isNotEmpty ? topic.title.trim() : first;
    return Container(
      key: const Key('irene-topic'),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          Icon(Icons.description_outlined, size: 18, color: c.moonLit),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'About your page',
                  style: TextStyle(color: c.muted, fontSize: 11.5),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The empty chat: who Irene is, in a calm card, and a few ways to begin.
class _Intro extends StatelessWidget {
  const _Intro({required this.onStarter, required this.hasTopic});

  final Future<void> Function([String?]) onStarter;
  final bool hasTopic;

  static const starters = [
    'I had a rough day',
    "I can't sleep",
    "I'm stressed about exams",
  ];

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      children: [
        Container(
          key: const Key('irene-intro'),
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(22),
            border: c.shadow.isEmpty ? Border.all(color: c.line) : null,
            boxShadow: c.shadow,
          ),
          child: Column(
            children: [
              const IreneMoon(size: 64, listening: true),
              const SizedBox(height: 12),
              Text(
                hasTopic ? 'What would you like to say about it?' : "Hi, I'm Irene.",
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                hasTopic
                    ? 'I will read your page as we talk. Nothing else from '
                          'Write it down is shared.'
                    : 'I listen, help you make sense of things and suggest '
                          "small steps. I'm an AI, not a therapist.",
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 13.5, height: 1.45),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                key: const Key('irene-intro-about'),
                onPressed: () => showAboutIrene(context),
                icon: const Icon(Icons.info_outline_rounded, size: 18),
                label: const Text('How Irene works'),
              ),
            ],
          ),
        ),
        if (!hasTopic) ...[
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < starters.length; i++)
                ActionChip(
                  key: Key('irene-starter-$i'),
                  label: Text(starters[i]),
                  onPressed: () => onStarter(starters[i]),
                  backgroundColor: c.surface2,
                  side: BorderSide(color: c.line),
                  shape: const StadiumBorder(),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final IreneMessage message;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final user = message.isUser;
    final waiting = !message.done && message.text.isEmpty;
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * (user ? 0.78 : 0.74),
      ),
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: user ? c.button : c.surface,
        border: user ? null : Border.all(color: c.line),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(user ? 18 : 6),
          bottomRight: Radius.circular(user ? 6 : 18),
        ),
      ),
      child: waiting
          ? const _Typing(key: Key('irene-typing'))
          : SelectableText(
              message.text,
              style: TextStyle(
                color: user ? c.onButton : c.text,
                fontSize: 15,
                height: 1.45,
              ),
            ),
    );
    if (user) {
      return Align(alignment: Alignment.centerRight, child: bubble);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 6, right: 8),
          child: IreneMoon(size: 26),
        ),
        Flexible(child: bubble),
      ],
    );
  }
}

/// Three soft dots while Irene is answering.
class _Typing extends StatefulWidget {
  const _Typing({super.key});

  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return SizedBox(
      width: 40,
      height: 20,
      child: AnimatedBuilder(
        animation: _t,
        builder: (_, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 3; i++)
              Opacity(
                opacity: 0.35 + 0.65 * _pulse((_t.value - i * 0.18) % 1),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: c.muted,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static double _pulse(double x) => x < 0.5 ? x * 2 : (1 - x) * 2;
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.busy,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool busy;
  final Future<void> Function([String?]) onSend;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 10, 10),
      decoration: BoxDecoration(
        color: c.ground,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              key: const Key('irene-input'),
              controller: controller,
              minLines: 1,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(color: c.text, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Write to Irene',
                hintStyle: TextStyle(color: c.faint),
                filled: true,
                fillColor: c.surface2,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: c.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: c.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: c.accent),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox.square(
            dimension: 46,
            child: IconButton.filled(
              key: const Key('irene-send'),
              tooltip: 'Send',
              onPressed: busy ? null : () => onSend(),
              style: IconButton.styleFrom(
                backgroundColor: c.button,
                foregroundColor: c.onButton,
                disabledBackgroundColor: c.surface2,
              ),
              icon: const Icon(Icons.arrow_upward_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
