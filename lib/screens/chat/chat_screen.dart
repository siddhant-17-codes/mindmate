import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mindmate/controllers/chat_controller.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:url_launcher/url_launcher.dart';

// Palette from the MindMate 2.0 plan. Ember is reserved for the crisis card.
const _paper = Color(0xFFFAF7F2);
const _oat = Color(0xFFF2EDE4);
const _sageMist = Color(0xFFDCE6DD);
const _deepSage = Color(0xFF4F6F58);
const _ink = Color(0xFF2F3A33);
const _stone = Color(0xFF66706A);
const _ember = Color(0xFFB4513F);

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatController c = Get.put(ChatController());
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final Worker _follow;

  @override
  void initState() {
    super.initState();
    // Keep the newest text in view while a reply streams in.
    _follow = ever(c.messages, (_) => _toBottom());
  }

  @override
  void dispose() {
    _follow.dispose();
    _input.dispose();
    _scroll.dispose();
    Get.delete<ChatController>();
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

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty || c.busy.value) return;
    _input.clear();
    c.send(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        backgroundColor: _paper,
        surfaceTintColor: _paper,
        foregroundColor: _ink,
        elevation: 0,
        title: const Text(
          'Companion',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Obx(
              () =>
                  c.crisis.value
                      ? _CrisisCard(line: c.help.value ?? HelpLine.teleManas)
                      : const SizedBox.shrink(),
            ),
            Expanded(
              child: Obx(
                () =>
                    c.messages.isEmpty
                        ? const _Empty()
                        : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          itemCount: c.messages.length,
                          itemBuilder:
                              (_, i) => _Bubble(
                                message: c.messages[i],
                                isLast: i == c.messages.length - 1,
                                onRetry: c.retry,
                              ),
                        ),
              ),
            ),
            _Composer(controller: _input, busy: c.busy, onSend: _send),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 36),
        child: Text(
          "What's on your mind? I'm here to listen.\n\n"
          "I'm an AI companion, not a therapist. In an emergency, "
          'call Tele-MANAS on 14416.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _stone, height: 1.5),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.isLast,
    required this.onRetry,
  });

  final ChatMessage message;
  final bool isLast;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final user = message.isUser;
    return Obx(() {
      final status = message.status.value;
      final text = message.text.value;
      final failed = status == MessageStatus.failed;
      final waiting = status == MessageStatus.streaming && text.isEmpty;

      return Align(
        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment:
              user ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.8,
              ),
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: user ? _deepSage : (failed ? _oat : _sageMist),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(user ? 18 : 4),
                  bottomRight: Radius.circular(user ? 4 : 18),
                ),
              ),
              child:
                  waiting
                      ? const _Typing()
                      : Text(
                        text,
                        style: TextStyle(
                          color: user ? Colors.white : (failed ? _stone : _ink),
                          height: 1.4,
                          fontStyle: failed ? FontStyle.italic : null,
                        ),
                      ),
            ),
            if (failed && isLast)
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18, color: _deepSage),
                label: const Text('Try again', style: TextStyle(color: _deepSage)),
              ),
          ],
        ),
      );
    });
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 36,
      height: 18,
      child: Center(
        child: SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2, color: _deepSage),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.busy,
    required this.onSend,
  });

  final TextEditingController controller;
  final RxBool busy;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _paper,
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 5,
              maxLength: ChatController.maxChars,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Write a message',
                counterText: '',
                filled: true,
                fillColor: _oat,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Obx(
            () => IconButton.filled(
              tooltip: 'Send',
              onPressed: busy.value ? null : onSend,
              style: IconButton.styleFrom(backgroundColor: _deepSage),
              icon:
                  busy.value
                      ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                      : const Icon(Icons.arrow_upward, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pinned once the conversation shows crisis risk. Calling opens the dialer
/// with the number filled in; the person still presses call themselves.
class _CrisisCard extends StatelessWidget {
  const _CrisisCard({required this.line});

  final HelpLine line;

  Future<void> _call() async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: line.phone));
    if (!ok) {
      Get.snackbar('Call ${line.name}', 'Dial ${line.phone} from your phone.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _ember,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "You don't have to go through this alone.",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${line.name} · ${line.phone}'
            '${line.note.isEmpty ? '' : '\n${line.note}'}',
            style: const TextStyle(color: Colors.white, height: 1.4),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _call,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _ember,
            ),
            icon: const Icon(Icons.call),
            label: Text('Call ${line.phone}'),
          ),
        ],
      ),
    );
  }
}
