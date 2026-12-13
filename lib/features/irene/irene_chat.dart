import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../services/api/companion_api.dart';

/// A page the person chose to talk about. It goes with every message of
/// this conversation, and nowhere else.
class IreneTopic {
  const IreneTopic({required this.title, required this.text});
  final String title;
  final String text;
}

/// One message on screen.
class IreneMessage {
  IreneMessage({required this.role, this.text = '', this.done = true});

  final String role; // 'user' | 'assistant'
  String text;
  bool done;
  RiskLevel risk = RiskLevel.none;

  /// Which rung answered (a model name, `steady`, or `safety-script`).
  /// Kept for timing and tests; never shown.
  String? model;

  bool get isUser => role == 'user';
}

/// Where finished messages are saved. Saving never blocks the conversation.
abstract interface class ChatSaver {
  Future<void> save(String role, String text, RiskLevel risk);
}

class NoChatSaver implements ChatSaver {
  const NoChatSaver();
  @override
  Future<void> save(String role, String text, RiskLevel risk) async {}
}

/// Saves under users/{uid}/chats/{session}/messages; deleted with the account.
class FirestoreChatSaver implements ChatSaver {
  DocumentReference<Map<String, dynamic>>? _session;

  @override
  Future<void> save(String role, String text, RiskLevel risk) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      _session ??= await _start(uid);
      await _session!.collection('messages').add({
        'role': role,
        'text': text.length > 8000 ? text.substring(0, 8000) : text,
        'risk': risk.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _session!.update({'updatedAt': FieldValue.serverTimestamp()});
    } catch (e) {
      if (kDebugMode) debugPrint('Chat not saved: $e');
    }
  }

  Future<DocumentReference<Map<String, dynamic>>> _start(String uid) async {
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

/// Why a message was not sent.
enum SendRefusal { empty, tooLong, busy }

/// One conversation with Irene.
///
/// A reply always comes: the server answers from the best rung it has, and
/// if the server cannot be reached at all (offline, timeout, any failure),
/// the phone answers from the same written-ahead replies (steady mode).
/// A crisis message shows the helpline at once from on-device rules, before
/// and whether or not the server answers.
class IreneChat extends ChangeNotifier {
  IreneChat({
    required CompanionApi api,
    required Future<SafetyRules?> rules,
    required Future<SteadyBank?> bank,
    this.saver = const NoChatSaver(),
    this.topic,
    String? Function()? summary,
  }) : _api = api,
       _rules = rules,
       _bank = bank,
       _summary = summary ?? (() => null);

  static const maxChars = 2000;

  /// Said when even the bundled replies could not be read.
  static const lastResort =
      "I'm here and listening. Could you tell me a little more about that?";

  final CompanionApi _api;
  final Future<SafetyRules?> _rules;
  final Future<SteadyBank?> _bank;
  final String? Function() _summary;
  final ChatSaver saver;
  final IreneTopic? topic;

  final messages = <IreneMessage>[];
  bool busy = false;

  /// Set once any message in this conversation was a crisis; the helpline
  /// then stays pinned for the rest of the conversation.
  bool crisis = false;
  HelpLine? help;

  /// The last reply's timing line; never contains message text.
  String? lastTiming;

  StreamSubscription<CompanionEvent>? _sub;
  bool _disposed = false;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _api.close();
    super.dispose();
  }

  /// Sends [raw]; returns why it was not sent, or null when it was.
  Future<SendRefusal?> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return SendRefusal.empty;
    if (busy) return SendRefusal.busy;
    if (text.length > maxChars) return SendRefusal.tooLong;

    // On-device check first, so a crisis shows the helpline even offline.
    final local = (await _rules)?.check(text).level ?? RiskLevel.none;
    if (local == RiskLevel.crisis) _raiseCrisis(HelpLine.teleManas);

    messages.add(IreneMessage(role: 'user', text: text)..risk = local);
    saver.save('user', text, local);
    await _reply(local);
    return null;
  }

  Future<void> _reply(RiskLevel local) async {
    final history = _history();
    final reply = IreneMessage(role: 'assistant', done: false);
    messages.add(reply);
    busy = true;
    _changed();

    final watch = Stopwatch()..start();
    int? firstEvent, firstDelta, doneAt;
    TimingEvent? server;
    var failed = false;

    final finished = Completer<void>();
    _sub = _api
        .chat(
          history,
          summary: _summary(),
          page: topic == null ? null : {'title': topic!.title, 'text': topic!.text},
        )
        .listen(
          (event) {
            firstEvent ??= watch.elapsedMilliseconds;
            if (event is DeltaEvent) firstDelta ??= watch.elapsedMilliseconds;
            if (event is TimingEvent) server = event;
            if (event is DoneEvent) doneAt = watch.elapsedMilliseconds;
            if (event is FailureEvent) failed = true;
            _apply(reply, event);
          },
          onDone: () {
            if (!finished.isCompleted) finished.complete();
          },
          onError: (Object _) {
            failed = true;
            if (!finished.isCompleted) finished.complete();
          },
          cancelOnError: true,
        );
    await finished.future;
    doneAt ??= watch.elapsedMilliseconds;
    lastTiming = formatChatTiming(
      firstEventMs: firstEvent,
      firstDeltaMs: firstDelta,
      doneMs: doneAt,
      server: server,
    );
    if (!kReleaseMode) debugPrint(lastTiming);

    // No answer from the server, or it broke off: answer here instead.
    if (failed || reply.text.trim().isEmpty) {
      reply.text = await _steady(history, local);
      reply.model = 'steady-phone';
    }
    reply.done = true;
    busy = false;
    saver.save('assistant', reply.text, reply.risk);
    _changed();
  }

  Future<String> _steady(List<ChatTurn> history, RiskLevel local) async {
    final bank = await _bank;
    if (bank == null) return lastResort;
    if (crisis || local == RiskLevel.crisis) return bank.crisisReply;
    return bank
        .reply([
          if (topic != null) SteadyTurn('user', topic!.text),
          for (final t in history) SteadyTurn(t.role, t.text),
        ])
        .text;
  }

  void _apply(IreneMessage reply, CompanionEvent event) {
    switch (event) {
      case RiskEvent(:final level, help: final line):
        reply.risk = level;
        if (line != null) help = line;
        if (level == RiskLevel.crisis) _raiseCrisis(line ?? HelpLine.teleManas);
      case ModelEvent(:final name):
        reply.model = name;
      case DeltaEvent(text: final piece):
        reply.text += piece;
      case RetractEvent(text: final replacement):
        reply.text = replacement;
      case FailureEvent():
        break; // answered from the phone once the stream ends
      case TimingEvent():
        break;
      case DoneEvent():
        break;
    }
    _changed();
  }

  void _raiseCrisis(HelpLine line) {
    crisis = true;
    help = line;
    _changed();
  }

  /// Finished turns only, oldest first.
  List<ChatTurn> _history() => [
    for (final m in messages)
      if (m.done && m.text.isNotEmpty) ChatTurn(m.role, m.text),
  ];
}
