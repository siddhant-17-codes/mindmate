import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:mindmate_core/mindmate_core.dart';

/// Base URL of the MindMate Worker. Override per build with
/// `--dart-define=MINDMATE_API=https://...` (e.g. a staging Worker).
const String kApiBase = String.fromEnvironment(
  'MINDMATE_API',
  defaultValue: 'https://mindmate-api.746siddhant.workers.dev',
);

/// One turn of the conversation as the backend expects it.
class ChatTurn {
  const ChatTurn(this.role, this.text);
  final String role; // 'user' | 'assistant'
  final String text;
  Map<String, String> toJson() => {'role': role, 'text': text};
}

/// Talks to `POST /v1/chat` and turns the SSE stream into [CompanionEvent]s.
///
/// Every failure, including no network, an expired session or a dead
/// stream, arrives as a [FailureEvent] with a stable code, so the UI has a
/// single path for errors and never sees a raw exception.
class CompanionApi {
  CompanionApi({http.Client? client, FirebaseAuth? auth})
    : _client = client ?? http.Client(),
      _authOverride = auth;

  final http.Client _client;
  final FirebaseAuth? _authOverride;
  // Resolved on use, so constructing the API never needs Firebase (tests).
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  static const _connectTimeout = Duration(seconds: 20);
  static const _idleTimeout = Duration(seconds: 45);

  /// [summary] is the check-in summary the person allowed Irene to see;
  /// [page] is one journal page they chose to talk about (`title`, `text`);
  /// [returningHours] is set when they come back to the conversation after
  /// a gap; [localTime] is the phone's clock, so Irene can be gentle about
  /// the hour (she is told never to mention it).
  Stream<CompanionEvent> chat(
    List<ChatTurn> turns, {
    String? summary,
    Map<String, String>? page,
    int? returningHours,
    List<String> shown = const [],
    Map<String, Object?>? step,
    DateTime? localTime,
  }) async* {
    final user = _auth.currentUser;
    if (user == null) {
      yield const FailureEvent('unauthenticated', 'Sign in again to continue.');
      return;
    }
    final body = jsonEncode({
      'messages': turns.map((t) => t.toJson()).toList(),
      if ((summary != null && summary.isNotEmpty) ||
          page != null ||
          returningHours != null ||
          shown.isNotEmpty ||
          step != null ||
          localTime != null)
        'context': {
          if (summary != null && summary.isNotEmpty) 'summary': summary,
          if (page != null) 'page': page,
          if (returningHours != null) 'returningHours': returningHours,
          if (shown.isNotEmpty) 'shown': shown,
          if (step != null) 'step': step,
          if (localTime != null)
            'local': {
              'hour': localTime.hour,
              'minute': localTime.minute,
              'weekday': localTime.weekday,
            },
        },
    });

    http.StreamedResponse? res;
    try {
      res = await _send(await user.getIdToken(), body);
      if (res.statusCode == 401 || res.statusCode == 403) {
        // The token may have expired, or may predate the email being
        // verified (the server reads that from the token): force a fresh
        // one and retry once.
        await res.stream.drain<void>();
        res = await _send(await user.getIdToken(true), body);
      }
    } on SocketException {
      yield const FailureEvent(
        'offline',
        "You're offline. Check your connection and try again.",
      );
      return;
    } on TimeoutException {
      yield const FailureEvent(
        'timeout',
        'The companion is taking too long to answer. Try again.',
      );
      return;
    } on http.ClientException {
      yield const FailureEvent(
        'offline',
        "Couldn't reach MindMate. Check your connection and try again.",
      );
      return;
    }

    if (res.statusCode != 200) {
      yield await _errorFrom(res);
      return;
    }

    final parser = SseParser();
    var finished = false;
    try {
      await for (final chunk in res.stream
          .transform(utf8.decoder)
          .timeout(_idleTimeout)) {
        for (final frame in parser.add(chunk)) {
          final event = CompanionEvent.fromFrame(frame);
          if (event == null) continue;
          if (event is DoneEvent || event is FailureEvent) finished = true;
          yield event;
        }
      }
    } on TimeoutException {
      yield const FailureEvent(
        'timeout',
        'The reply stopped coming. Try again.',
      );
      return;
    } on Object {
      yield const FailureEvent(
        'stream_failed',
        'The connection dropped. Try again.',
      );
      return;
    }
    if (!finished) {
      yield const FailureEvent(
        'stream_failed',
        'The connection dropped. Try again.',
      );
    }
  }

  Future<http.StreamedResponse> _send(String? token, String body) {
    final req =
        http.Request('POST', Uri.parse('$kApiBase/v1/chat'))
          ..headers.addAll({
            'content-type': 'application/json',
            'accept': 'text/event-stream',
            if (token != null) 'authorization': 'Bearer $token',
          })
          ..body = body;
    return _client.send(req).timeout(_connectTimeout);
  }

  Future<FailureEvent> _errorFrom(http.StreamedResponse res) async {
    try {
      final text = await res.stream.bytesToString();
      final err = (jsonDecode(text) as Map<String, dynamic>)['error'];
      if (err is Map) {
        return FailureEvent(
          '${err['code'] ?? 'http_${res.statusCode}'}',
          '${err['message'] ?? 'Something went wrong. Try again.'}',
        );
      }
    } catch (_) {}
    return FailureEvent(
      'http_${res.statusCode}',
      'Something went wrong on our side. Try again shortly.',
    );
  }

  void close() => _client.close();
}
