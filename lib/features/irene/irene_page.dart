import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../services/api/companion_api.dart';
import '../../ui/mm_themed.dart';
import '../../ui/sky_header.dart';
import '../../widgets/help_card.dart';
import '../checkin/checkin_store.dart';
import '../today/today_page.dart' show firstNameProvider, greetingFor;
import 'about_irene_sheet.dart';
import 'irene_bubbles.dart';
import 'irene_chat.dart';
import 'irene_history_store.dart';
import 'irene_settings.dart';
import 'message_actions_sheet.dart';
import 'past_chats_sheet.dart';

/// Makes the API client; tests swap in a scripted one.
final companionApiProvider = Provider<CompanionApi Function()>(
  (ref) => CompanionApi.new,
);

/// The conversation with Irene. The dock and Today open the ongoing one;
/// a page in Write it down opens the one about that page ([topic]); Past
/// chats opens one by [conversationId].
class IrenePage extends ConsumerWidget {
  const IrenePage({super.key, this.topic, this.conversationId});

  final IreneTopic? topic;
  final String? conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(ireneHistoryProvider);
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          return history.when(
            data:
                (h) => _IreneChatView(
                  history: h,
                  topic: topic,
                  conversationId: conversationId,
                ),
            loading:
                () => Scaffold(
                  backgroundColor: c.ground,
                  body: const Center(child: CircularProgressIndicator()),
                ),
            error:
                (_, _) => Scaffold(
                  backgroundColor: c.ground,
                  appBar: AppBar(backgroundColor: c.ground),
                  body: Center(
                    child: Text(
                      'Irene could not open. Please try again.',
                      style: TextStyle(color: c.muted),
                    ),
                  ),
                ),
          );
        },
      ),
    );
  }
}

class _IreneChatView extends ConsumerStatefulWidget {
  const _IreneChatView({
    required this.history,
    this.topic,
    this.conversationId,
  });

  final IreneHistory history;
  final IreneTopic? topic;
  final String? conversationId;

  @override
  ConsumerState<_IreneChatView> createState() => _IreneChatViewState();
}

class _IreneChatViewState extends ConsumerState<_IreneChatView> {
  IreneChat? _chat;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  bool _awayFromEnd = false;
  int _seen = 0;

  /// The message being edited, if any.
  IreneMessage? _editing;

  @override
  void initState() {
    super.initState();
    _open(id: widget.conversationId, topic: widget.topic);
    _scroll.addListener(_onScroll);
    _input.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  /// Shows a conversation: by id, about a page, or the ongoing one.
  void _open({String? id, IreneTopic? topic}) {
    final old = _chat;
    final conversation = widget.history.open(
      id: id,
      topicTitle: topic?.title,
      topicText: topic?.text,
    );
    _chat = IreneChat(
      api: ref.read(companionApiProvider)(),
      rules: ref.read(safetyRulesProvider.future),
      bank: ref.read(steadyBankProvider.future),
      history: widget.history,
      conversation: conversation,
      summary: () => ref.read(ireneContextProvider),
    )..addListener(_onChat);
    _seen = _chat!.messages.length;
    old?.removeListener(_onChat);
    old?.dispose();
    _awayFromEnd = false;
    _jumpToEnd();
  }

  @override
  void dispose() {
    _chat?.dispose();
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  IreneChat get chat => _chat!;

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final away =
        _scroll.position.maxScrollExtent - _scroll.position.pixels > 240;
    if (away != _awayFromEnd) setState(() => _awayFromEnd = away);
  }

  /// Follows a reply as it streams in, unless the person scrolled up to read.
  void _onChat() {
    final grew = chat.messages.length != _seen;
    _seen = chat.messages.length;
    if (grew || !_awayFromEnd) _toEnd();
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _jumpToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _send([String? text]) async {
    final raw = text ?? _input.text;
    if (raw.trim().isEmpty || chat.busy) return;
    if (raw.trim().length > IreneChat.maxChars) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keep a message under 2,000 characters.'),
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    final replacing = _editing?.id;
    _input.clear();
    _awayFromEnd = false;
    setState(() => _editing = null);
    await chat.send(raw, replacing: replacing);
  }

  Future<void> _actions(IreneMessage m) async {
    final pick = await showMessageActions(
      context,
      message: m,
      canChange: chat.canChange,
    );
    if (!mounted || pick == null) return;
    switch (pick) {
      case MessageAction.copy:
        await copyIreneMessage(context, m);
      case MessageAction.edit:
        setState(() => _editing = m);
        _input.text = m.text;
        _input.selection = TextSelection.collapsed(offset: m.text.length);
        _focus.requestFocus();
      case MessageAction.delete:
        if (!await confirmDeleteMessage(context) || !mounted) return;
        if (_editing?.id == m.id) _stopEditing();
        chat.deleteMessage(m.id);
    }
  }

  void _stopEditing() {
    _input.clear();
    setState(() => _editing = null);
  }

  void _startFresh() {
    if (chat.messages.isEmpty || chat.busy) return;
    widget.history.startFresh();
    setState(() => _open());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Started fresh. Your earlier chat is in Past chats.'),
        ),
      );
  }

  Future<void> _pastChats() async {
    final id = await showPastChats(context, openId: chat.conversation.id);
    if (id == null || !mounted) return;
    setState(() => _open(id: id));
  }

  @override
  Widget build(BuildContext context) {
    // Keep the bank and the context warm while the chat is open.
    ref.watch(steadyBankProvider);
    ref.watch(ireneContextProvider);
    final c = MmColors.of(context);
    return Scaffold(
      backgroundColor: c.ground,
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 300,
            child: _Sky(),
          ),
          SafeArea(
            child: ListenableBuilder(
              listenable: chat,
              builder:
                  (context, _) => Column(
                    children: [
                      _Header(
                        busy: chat.busy,
                        onBack: () => Navigator.maybePop(context),
                        onPast: _pastChats,
                        onMenu: _menu,
                      ),
                      if (chat.topic != null) _TopicChip(topic: chat.topic!),
                      if (chat.crisis)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                          child: HelpCard(
                            key: const Key('irene-help'),
                            line: chat.help ?? HelpLine.teleManas,
                          ),
                        ),
                      Expanded(
                        child:
                            chat.messages.isEmpty
                                ? _Welcome(
                                  onStarter: _send,
                                  hasTopic: chat.topic != null,
                                  now: widget.history.now(),
                                )
                                : Stack(
                                  children: [
                                    _messages(),
                                    if (_awayFromEnd)
                                      Positioned(
                                        right: 16,
                                        bottom: 10,
                                        child: _JumpButton(
                                          onTap: () {
                                            _awayFromEnd = false;
                                            _toEnd();
                                          },
                                        ),
                                      ),
                                  ],
                                ),
                      ),
                      _Composer(
                        controller: _input,
                        focus: _focus,
                        editing: _editing != null,
                        onCancelEdit: _stopEditing,
                        busy: chat.busy,
                        hint:
                            chat.topic != null
                                ? 'Write about your page'
                                : 'Write to Irene',
                        onSend: _send,
                      ),
                    ],
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messages() {
    final items = <Widget>[];
    final list = chat.messages;
    final today = widget.history.now();
    for (var i = 0; i < list.length; i++) {
      final m = list[i];
      final prev = i > 0 ? list[i - 1] : null;
      final next = i + 1 < list.length ? list[i + 1] : null;
      final newDay = prev == null || !ireneSameDay(prev.at, m.at);
      if (newDay) {
        items.add(
          DayDivider(
            key: ValueKey('day-${m.at.year}-${m.at.month}-${m.at.day}'),
            label: ireneDayLabel(m.at, today),
          ),
        );
      }
      final tight =
          !newDay &&
          prev.role == m.role &&
          m.at.difference(prev.at) < const Duration(minutes: 3);
      final lastOfRun =
          next == null ||
          next.role != m.role ||
          !ireneSameDay(next.at, m.at);
      items.add(
        IreneBubble(
          key: ValueKey(m.id),
          message: m,
          tight: tight,
          today: today,
          onActions: _actions,
          onStepBack: (m, {required finished, feel}) {
            chat.stepBack(m, finished: finished, feel: feel);
            _toEnd();
          },
          showAvatar: !m.isUser && lastOfRun,
        ),
      );
    }
    // Back from a step Irene suggested: a few ways to carry on, as things
    // a person would say. They go once the person writes anything.
    final back = ireneStepBack(chat.conversation);
    if (back != null && !chat.busy) {
      items.add(
        _FollowUps(
          key: const Key('irene-followups'),
          choices: ireneFollowUps(back.outcome, stepId: back.suggest),
          onPick: _send,
        ),
      );
    }
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
      children: items,
    );
  }

  Future<void> _menu() async {
    final c = MmColors.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder:
          (_) => MmThemed(
            child: Builder(
              builder:
                  (context) => Container(
                    decoration: BoxDecoration(
                      color:
                          Theme.of(context).bottomSheetTheme.backgroundColor ??
                          c.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _MenuItem(
                              key: const Key('irene-start-fresh'),
                              icon: Icons.add_comment_outlined,
                              title: 'Start fresh',
                              subtitle:
                                  chat.messages.isEmpty
                                      ? 'This chat is already empty'
                                      : 'This chat moves to Past chats',
                              enabled: chat.messages.isNotEmpty && !chat.busy,
                              onTap: () => Navigator.pop(context, 'fresh'),
                            ),
                            _MenuItem(
                              key: const Key('irene-menu-past'),
                              icon: Icons.history_rounded,
                              title: 'Past chats',
                              subtitle: 'Read or carry on an earlier chat',
                              onTap: () => Navigator.pop(context, 'past'),
                            ),
                            _MenuItem(
                              key: const Key('irene-about'),
                              icon: Icons.info_outline_rounded,
                              title: 'About Irene',
                              subtitle: 'How she works and what she sees',
                              onTap: () => Navigator.pop(context, 'about'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ),
          ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'fresh':
        _startFresh();
      case 'past':
        await _pastChats();
      case 'about':
        await showAboutIrene(context);
    }
  }
}

/// The sky behind the top of the chat: the Moonrise gradient, with stars at
/// night, fading into the page.
class _Sky extends StatelessWidget {
  const _Sky();

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.skyTop, c.skyBottom, c.ground],
          stops: const [0, 0.42, 1],
        ),
      ),
      // The stars and contour lines fade out before the sky meets the page.
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback:
            (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0, 0.35, 0.8],
            ).createShader(rect),
        child: CustomPaint(
          size: Size.infinite,
          painter: SkyPainter(c, night: c.shadow.isEmpty),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.busy,
    required this.onBack,
    required this.onPast,
    required this.onMenu,
  });

  final bool busy;
  final VoidCallback onBack;
  final VoidCallback onPast;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Back',
            onPressed: onBack,
            icon: Icon(Icons.arrow_back_rounded, color: c.text),
          ),
          BreathingMoon(size: 38, active: busy),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Irene',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: c.text,
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    busy ? 'Writing…' : 'AI companion, not a person',
                    key: ValueKey(busy),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: TextStyle(fontSize: 11.5, color: c.muted),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            key: const Key('irene-past'),
            tooltip: 'Past chats',
            onPressed: onPast,
            icon: Icon(Icons.history_rounded, color: c.text),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            key: const Key('irene-menu'),
            tooltip: 'More',
            onPressed: onMenu,
            icon: Icon(Icons.more_vert_rounded, color: c.text),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: ListTile(
        enabled: enabled,
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: c.surface2,
            shape: BoxShape.circle,
            border: Border.all(color: c.line),
          ),
          child: Icon(icon, size: 19, color: c.moonLit),
        ),
        title: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.w700, color: c.text),
        ),
        subtitle: Text(subtitle, style: TextStyle(color: c.muted)),
      ),
    );
  }
}

/// The page this conversation is about, shown under the header.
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
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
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
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: c.text,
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

/// Ways to begin, chosen for the time of day.
List<String> ireneStarters(DateTime now) {
  switch (dayPartAt(now)) {
    case DayPart.dawn:
    case DayPart.morning:
      return [
        'I woke up feeling low',
        "I'm anxious about today",
        'Help me plan a calm day',
      ];
    case DayPart.afternoon:
      return [
        "I'm stressed about exams",
        'I need a short break',
        'Something is bothering me',
      ];
    case DayPart.evening:
    case DayPart.lateEvening:
      return [
        'I had a rough day',
        'I want to talk about my day',
        "I'm feeling lonely",
      ];
    case DayPart.night:
    case DayPart.smallHours:
      return [
        "I can't sleep",
        "My mind won't stop racing",
        'I just need someone to talk to',
      ];
  }
}

/// What to ask, for the time of day.
String ireneOpening(DateTime now) {
  switch (dayPartAt(now)) {
    case DayPart.dawn:
      return "You're up early. I'm here.";
    case DayPart.morning:
      return 'How are you starting the day?';
    case DayPart.afternoon:
      return 'How is your day going?';
    case DayPart.evening:
      return "What's on your mind this evening?";
    case DayPart.lateEvening:
      return 'How did today go?';
    case DayPart.night:
      return 'Winding down, or still wired? I am here.';
    case DayPart.smallHours:
      return "Can't switch off? I'm here.";
  }
}

/// An empty conversation: Irene, a greeting, and a few ways to begin.
class _Welcome extends ConsumerWidget {
  const _Welcome({
    required this.onStarter,
    required this.hasTopic,
    required this.now,
  });

  final Future<void> Function([String?]) onStarter;
  final bool hasTopic;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final name = ref.watch(firstNameProvider).valueOrNull;
    final starters = ireneStarters(now);
    final title =
        hasTopic
            ? 'What would you like to say about it?'
            : name == null
            ? '${greetingFor(now)}.'
            : '${greetingFor(now)}, $name.';
    return ListView(
      key: const Key('irene-intro'),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
      children: [
        const Center(child: BreathingMoon(size: 104, active: true, breaths: 3)),
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontSize: 26,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          hasTopic
              ? 'I will read your page as we talk. Nothing else from Write it '
                  'down is shared.'
              : ireneOpening(now),
          textAlign: TextAlign.center,
          style: TextStyle(color: c.muted, fontSize: 15, height: 1.45),
        ),
        if (!hasTopic) ...[
          const SizedBox(height: 26),
          for (var i = 0; i < starters.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _Starter(
                key: Key('irene-starter-$i'),
                text: starters[i],
                onTap: () => onStarter(starters[i]),
              ),
            ),
        ],
        const SizedBox(height: 14),
        Center(
          child: TextButton.icon(
            key: const Key('irene-intro-about'),
            onPressed: () => showAboutIrene(context),
            icon: Icon(Icons.info_outline_rounded, size: 17, color: c.muted),
            label: Text(
              "I'm an AI, not a therapist. How I work",
              style: TextStyle(color: c.muted, fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }
}

class _Starter extends StatelessWidget {
  const _Starter({super.key, required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: c.shadow.isEmpty ? BorderSide(color: c.line) : BorderSide.none,
      ),
      elevation: 0,
      shadowColor: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow:
                c.shadow.isEmpty
                    ? null
                    : const [
                      BoxShadow(
                        color: Color(0x101C1D45),
                        blurRadius: 12,
                        offset: Offset(0, 3),
                      ),
                    ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.text,
                  ),
                ),
              ),
              Icon(Icons.arrow_forward_rounded, size: 18, color: c.moonLit),
            ],
          ),
        ),
      ),
    );
  }
}

class _JumpButton extends StatelessWidget {
  const _JumpButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Material(
      key: const Key('irene-jump'),
      color: c.surface,
      shape: CircleBorder(side: BorderSide(color: c.line)),
      elevation: 3,
      shadowColor: const Color(0x331C1D45),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(Icons.arrow_downward_rounded, size: 20, color: c.text),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focus,
    required this.editing,
    required this.onCancelEdit,
    required this.busy,
    required this.hint,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final bool editing;
  final VoidCallback onCancelEdit;
  final bool busy;
  final String hint;
  final Future<void> Function([String?]) onSend;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final ready = controller.text.trim().isNotEmpty && !busy;
    final length = controller.text.trim().length;
    final nearLimit = length > IreneChat.maxChars - 200;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (editing)
            Container(
              key: const Key('irene-editing'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
              decoration: BoxDecoration(
                color: c.surface2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 16, color: c.moonLit),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Editing your message. Irene will answer again from here.',
                      style: TextStyle(
                        color: c.muted,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('irene-edit-cancel'),
                    tooltip: 'Cancel editing',
                    visualDensity: VisualDensity.compact,
                    onPressed: onCancelEdit,
                    icon: Icon(Icons.close_rounded, size: 18, color: c.faint),
                  ),
                ],
              ),
            ),
          Container(
        padding: const EdgeInsets.fromLTRB(16, 4, 5, 4),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: focus.hasFocus ? c.accent : c.line),
          boxShadow:
              c.shadow.isEmpty
                  ? null
                  : const [
                    BoxShadow(
                      color: Color(0x141C1D45),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                key: const Key('irene-input'),
                controller: controller,
                focusNode: focus,
                minLines: 1,
                maxLines: 5,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(color: c.text, fontSize: 15, height: 1.4),
                cursorColor: c.accent,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(color: c.faint),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 42,
              height: 42,
              margin: const EdgeInsets.only(bottom: 1),
              decoration: BoxDecoration(
                color: ready ? c.button : c.surface2,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                key: const Key('irene-send'),
                tooltip: 'Send',
                padding: EdgeInsets.zero,
                onPressed: ready ? () => onSend() : null,
                icon: Icon(
                  Icons.arrow_upward_rounded,
                  size: 21,
                  color: ready ? c.onButton : c.faint,
                ),
              ),
            ),
          ],
        ),
      ),
          if (nearLimit)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 10),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '$length / ${IreneChat.maxChars}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: length > IreneChat.maxChars
                        ? const Color(0xFFE5484D)
                        : c.faint,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Ways to carry on after a step, as things a person would say.
class _FollowUps extends StatelessWidget {
  const _FollowUps({super.key, required this.choices, required this.onPick});

  final List<String> choices;
  final Future<void> Function([String?]) onPick;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12, left: 40),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < choices.length; i++)
            ActionChip(
              key: Key('irene-followup-$i'),
              label: Text(choices[i]),
              onPressed: () => onPick(choices[i]),
              backgroundColor: c.surface2,
              side: BorderSide(color: c.accent.withValues(alpha: 0.5)),
              labelStyle: TextStyle(
                color: c.text,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
              shape: const StadiumBorder(),
            ),
        ],
      ),
    );
  }
}
