import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../services/api/companion_api.dart';
import 'irene_history_store.dart';

/// A page the person chose to talk about. It goes with every message of
/// this conversation, and nowhere else.
class IreneTopic {
  const IreneTopic({required this.title, required this.text});
  final String title;
  final String text;
}

/// One message on screen.
class IreneMessage {
  IreneMessage({
    required this.id,
    required this.role,
    required this.at,
    this.text = '',
    this.done = true,
    this.deleted = false,
  });

  final String id;
  final String role; // 'user' | 'assistant'
  final DateTime at;
  String text;
  bool done;

  /// The person deleted it; only a marker is shown.
  bool deleted;

  /// A step from the app offered with this reply (moment or practice id).
  String? suggestion;

  /// How that step went, once the person came back (see [IreneEntry.outcome]).
  String? outcome;
  RiskLevel risk = RiskLevel.none;

  /// Which rung answered (a model name, `steady`, or `safety-script`).
  /// Kept for timing and tests; never shown.
  String? model;

  bool get isUser => role == 'user';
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
    required this.history,
    required this.conversation,
    String? Function()? summary,
  }) : _api = api,
       _rules = rules,
       _bank = bank,
       _summary = summary ?? (() => null) {
    final now = history.now();
    for (final e in conversation.entries) {
      messages.add(
        IreneMessage(
          id: e.id,
          role: e.role,
          at: e.at,
          text: e.text,
          deleted: e.deleted,
        )
          ..risk = e.risk
          ..suggestion = e.suggest
          ..outcome = e.outcome,
      );
      // A crisis in the last day keeps the helpline pinned when the
      // conversation is opened again.
      if (e.risk == RiskLevel.crisis &&
          now.difference(e.at) < const Duration(hours: 24)) {
        crisis = true;
        help = HelpLine.teleManas;
      }
    }
  }

  static const maxChars = 2000;

  /// Said when even the bundled replies could not be read.
  static const lastResort =
      "I'm here and listening. Could you tell me a little more about that?";

  final CompanionApi _api;
  final Future<SafetyRules?> _rules;
  final Future<SteadyBank?> _bank;
  final String? Function() _summary;

  /// Where messages are kept; shared with every other screen.
  final IreneHistory history;

  /// The conversation on screen.
  final IreneConversation conversation;

  /// The page this conversation is about, if any.
  IreneTopic? get topic =>
      conversation.hasTopic
          ? IreneTopic(
            title: conversation.topicTitle ?? '',
            text: conversation.topicText!,
          )
          : null;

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

  /// Tidies what was typed or pasted: no space at the ends of lines, and at
  /// most one blank line in a row.
  static String tidy(String raw) => raw
      .replaceAll('\r\n', '\n')
      .split('\n')
      .map((l) => l.trimRight())
      .join('\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  /// Sends [raw]; returns why it was not sent, or null when it was. With
  /// [replacing], that message of the person's and everything after it are
  /// taken back first, so the new text takes its place.
  Future<SendRefusal?> send(String raw, {String? replacing}) async {
    final text = tidy(raw);
    if (text.isEmpty) return SendRefusal.empty;
    if (busy) return SendRefusal.busy;
    if (text.length > maxChars) return SendRefusal.tooLong;
    if (replacing != null) _takeBackFrom(replacing);

    // On-device check first, so a crisis shows the helpline even offline.
    final local = (await _rules)?.check(text).level ?? RiskLevel.none;
    if (local == RiskLevel.crisis) _raiseCrisis(HelpLine.teleManas);

    final now = history.now();
    final returning = ireneReturningHours(conversation, now);
    // Read before this message is added: it is about the step just done.
    final step = _stepContext();
    final entry = IreneEntry(
      id: IreneHistory.newId(),
      role: 'user',
      text: text,
      at: now,
      risk: local,
    );
    messages.add(
      IreneMessage(id: entry.id, role: 'user', at: now, text: text)
        ..risk = local,
    );
    history.record(conversation, entry);
    await _reply(local, returning, step);
    return null;
  }

  /// Whether a message can be deleted or edited right now.
  bool get canChange => !busy;

  /// Deletes one message, here and in the account. Irene no longer sees it;
  /// a marker stays where it was so the conversation keeps its order.
  void deleteMessage(String id) {
    if (busy) return;
    final at = messages.indexWhere((m) => m.id == id);
    if (at < 0) return;
    messages[at]
      ..text = ''
      ..deleted = true
      ..risk = RiskLevel.none;
    history.deleteMessages(conversation, [id]);
    _pinHelpline();
    _changed();
  }

  /// Takes back the message [id] and every message after it.
  void _takeBackFrom(String id) {
    final at = messages.indexWhere((m) => m.id == id);
    if (at < 0) return;
    final ids = [for (final m in messages.sublist(at)) m.id];
    messages.removeRange(at, messages.length);
    history.removeMessages(conversation, ids);
    _pinHelpline();
  }

  /// The helpline stays pinned only while a crisis message from the last
  /// day is still in the conversation.
  void _pinHelpline() {
    final now = history.now();
    final still = conversation.entries.any(
      (e) =>
          e.risk == RiskLevel.crisis &&
          now.difference(e.at) < const Duration(hours: 24),
    );
    if (crisis && !still) {
      crisis = false;
      help = null;
    }
  }

  /// The person came back from a step Irene suggested. Her next message
  /// carries what they did, so she can answer it; nothing is asked of them.
  void stepBack(IreneMessage reply, {required bool finished, MoodChange? feel}) {
    final outcome = !finished ? 'left' : (feel?.name ?? 'finished');
    reply.outcome = outcome;
    history.setOutcome(conversation, reply.id, outcome);
    _changed();
  }

  /// What the next message tells Irene about the step just done.
  Map<String, Object?>? _stepContext() {
    final back = ireneStepBack(conversation);
    if (back == null) return null;
    return {'id': back.suggest, 'outcome': back.outcome};
  }

  Future<void> _reply(
    RiskLevel local,
    int? returning,
    Map<String, Object?>? step,
  ) async {
    final turns = _turns();
    final reply = IreneMessage(
      id: IreneHistory.newId(),
      role: 'assistant',
      at: history.now(),
      done: false,
    );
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
          turns,
          summary: _summary(),
          page:
              topic == null
                  ? null
                  : {'title': topic!.title, 'text': topic!.text},
          returningHours: returning,
          shown: ireneShownSuggestions(conversation),
          step: step,
          localTime: history.now(),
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
      reply.suggestion = null;
      reply.text = await _steady(turns, local);
      reply.model = 'steady-phone';
    }
    reply.done = true;
    busy = false;
    history.record(
      conversation,
      IreneEntry(
        id: reply.id,
        role: 'assistant',
        text: reply.text,
        at: reply.at,
        risk: reply.risk,
        suggest: reply.suggestion,
        outcome: reply.outcome,
      ),
    );
    _changed();
  }

  Future<String> _steady(List<ChatTurn> turns, RiskLevel local) async {
    final bank = await _bank;
    if (bank == null) return lastResort;
    if (crisis || local == RiskLevel.crisis) return bank.crisisReply;
    return bank
        .reply([
          if (topic != null) SteadyTurn('user', topic!.text),
          for (final t in turns) SteadyTurn(t.role, t.text),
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
        reply.suggestion = null;
      case SuggestEvent(:final id):
        // Only a step this version of the app can open.
        if (ireneStepExists(id) && !crisis) reply.suggestion = id;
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

  /// What Irene is shown: the recent part of this conversation.
  List<ChatTurn> _turns() => [
    for (final e in ireneContextEntries(conversation, history.now()))
      ChatTurn(e.role, e.text),
  ];
}

/// Whether [id] is a moment or practice this app can open.
bool ireneStepExists(String id) =>
    momentById(id) != null || practiceById(id) != null;
