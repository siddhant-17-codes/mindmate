import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kReleaseMode, debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:get/get.dart';
import 'package:logger/logger.dart';
import 'package:mindmate/services/api/companion_api.dart';
import 'package:mindmate_core/mindmate_core.dart';

final Logger _log = Logger();

enum MessageStatus { streaming, done, failed }

/// A message on screen. [text] is observable so a streaming reply redraws
/// only its own bubble.
class ChatMessage {
  ChatMessage({
    required this.role,
    String text = '',
    MessageStatus status = MessageStatus.done,
  }) : text = text.obs,
       status = status.obs;

  final String role; // 'user' | 'assistant'
  final RxString text;
  final Rx<MessageStatus> status;
  final risk = RiskLevel.none.obs;
  String? errorCode;
  String? model;

  bool get isUser => role == 'user';
}

class ChatController extends GetxController {
  ChatController({CompanionApi? api, this.saveHistory = true})
    : _api = api ?? CompanionApi();

  /// Off in tests, where there is no Firebase.
  final bool saveHistory;

  static const maxChars = 2000;

  final CompanionApi _api;
  final messages = <ChatMessage>[].obs;
  final busy = false.obs;

  /// Set once any message in this conversation was a crisis; the crisis
  /// card then stays pinned for the rest of the session.
  final crisis = false.obs;
  final help = Rxn<HelpLine>();

  /// The last reply's timing line (see [formatChatTiming]); also printed in
  /// debug and profile builds so it can be read from the Debug Console.
  String? lastTiming;

  SafetyRules? _rules;
  DocumentReference<Map<String, dynamic>>? _session;
  StreamSubscription<CompanionEvent>? _sub;

  /// Completes when the on-device safety phrases are loaded.
  late final Future<void> rulesReady;

  @override
  void onInit() {
    super.onInit();
    rulesReady = _loadRules();
  }

  @override
  void onClose() {
    _sub?.cancel();
    _api.close();
    super.onClose();
  }

  Future<void> _loadRules() async {
    try {
      final raw = await rootBundle.loadString('shared/safety/phrases.json');
      _rules = SafetyRules.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      _log.w('Safety phrases not loaded; server checks still apply', error: e);
    }
  }

  /// Sends [raw] and streams the reply into a new assistant message.
  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || busy.value) return;
    if (text.length > maxChars) {
      Get.snackbar('Too long', 'Keep a message under $maxChars characters.');
      return;
    }

    // On-device check first: if the phone is offline or the server fails,
    // a crisis message still shows the helpline immediately. The phrases
    // load asynchronously when the screen opens; a message typed before
    // they finish must wait for them rather than skip the check.
    if (_rules == null) await rulesReady;
    final local = _rules?.check(text).level ?? RiskLevel.none;
    if (local == RiskLevel.crisis) _raiseCrisis(HelpLine.teleManas);

    messages.add(ChatMessage(role: 'user', text: text));
    _persist('user', text, local);
    await _stream(local);
  }

  /// Retries the last failed reply without re-sending the user's message.
  Future<void> retry() async {
    if (busy.value || messages.isEmpty) return;
    final last = messages.last;
    if (last.isUser || last.status.value != MessageStatus.failed) return;
    messages.removeLast();
    await _stream(RiskLevel.none);
  }

  Future<void> _stream(RiskLevel local) async {
    final reply = ChatMessage(role: 'assistant', status: MessageStatus.streaming);
    messages.add(reply);
    busy.value = true;

    final watch = Stopwatch()..start();
    int? firstEvent, firstDelta, doneAt;
    TimingEvent? server;

    final done = Completer<void>();
    _sub = _api
        .chat(_history())
        .listen(
          (event) {
            firstEvent ??= watch.elapsedMilliseconds;
            if (event is DeltaEvent) firstDelta ??= watch.elapsedMilliseconds;
            if (event is TimingEvent) server = event;
            if (event is DoneEvent) doneAt = watch.elapsedMilliseconds;
            _apply(reply, event);
          },
          onDone: () => done.complete(),
          onError: (Object e) {
            _fail(reply, 'stream_failed', 'The connection dropped. Try again.');
            done.complete();
          },
          cancelOnError: true,
        );
    await done.future;
    busy.value = false;
    doneAt ??= watch.elapsedMilliseconds;
    lastTiming = formatChatTiming(
      firstEventMs: firstEvent,
      firstDeltaMs: firstDelta,
      doneMs: doneAt,
      server: server,
    );
    if (!kReleaseMode) debugPrint(lastTiming);

    if (reply.status.value == MessageStatus.streaming) {
      // Stream ended without done/failure: treat what arrived as final.
      reply.status.value =
          reply.text.value.isEmpty ? MessageStatus.failed : MessageStatus.done;
    }
    if (reply.status.value == MessageStatus.done) {
      _persist('assistant', reply.text.value, reply.risk.value);
    }
  }

  void _apply(ChatMessage reply, CompanionEvent event) {
    switch (event) {
      case RiskEvent(:final level, help: final line):
        reply.risk.value = level;
        if (line != null) help.value = line;
        if (level == RiskLevel.crisis) {
          _raiseCrisis(line ?? HelpLine.teleManas);
        }
      case ModelEvent(:final name):
        reply.model = name;
      case DeltaEvent(text: final piece):
        reply.text.value += piece;
      case RetractEvent(text: final replacement):
        reply.text.value = replacement;
      case FailureEvent(:final code, :final message):
        _fail(reply, code, message);
      case TimingEvent():
        break; // read in _stream; nothing to show
      case DoneEvent():
        reply.status.value = MessageStatus.done;
    }
  }

  void _fail(ChatMessage reply, String code, String message) {
    reply
      ..errorCode = code
      ..text.value = message
      ..status.value = MessageStatus.failed;
  }

  void _raiseCrisis(HelpLine line) {
    crisis.value = true;
    help.value = line;
  }

  /// Completed turns only; failed replies and their error text never go
  /// back to the model.
  List<ChatTurn> _history() => [
    for (final m in messages)
      if (m.status.value == MessageStatus.done && m.text.value.isNotEmpty)
        ChatTurn(m.role, m.text.value),
  ];

  /// Best effort: saving must never block or break the conversation.
  Future<void> _persist(String role, String text, RiskLevel risk) async {
    if (!saveHistory) return;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      _session ??= await _startSession(uid);
      await _session!.collection('messages').add({
        'role': role,
        'text': text.length > 8000 ? text.substring(0, 8000) : text,
        'risk': risk.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _session!.update({'updatedAt': FieldValue.serverTimestamp()});
    } catch (e) {
      _log.w('Chat not saved', error: e);
    }
  }

  Future<DocumentReference<Map<String, dynamic>>> _startSession(
    String uid,
  ) async {
    final ref =
        FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('chats')
            .doc();
    await ref.set({
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref;
  }
}
