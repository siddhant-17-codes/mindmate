// CompanionApi against a scripted HTTP client: no network, no Firebase.
// Covers the paths every chat goes through: auth header, SSE parsing across
// chunk boundaries, the one-time token refresh on 401, and how each kind of
// failure reaches the UI as a FailureEvent (never a raw exception or body).
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mindmate/services/api/companion_api.dart';
import 'package:mindmate_core/mindmate_core.dart';

class _FakeUser extends Fake implements User {
  final forced = <bool>[];

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    forced.add(forceRefresh);
    return forceRefresh ? 'fresh-token' : 'old-token';
  }
}

class _FakeAuth extends Fake implements FirebaseAuth {
  _FakeAuth(this.currentUser);

  @override
  final User? currentUser;
}

/// One scripted response: status code and the body split into byte chunks.
class _Reply {
  const _Reply(this.status, this.chunks);
  final int status;
  final List<List<int>> chunks;
}

_Reply _sse(int status, List<String> textChunks) =>
    _Reply(status, [for (final c in textChunks) utf8.encode(c)]);

String _frame(String event, Object data) =>
    'event: $event\ndata: ${jsonEncode(data)}\n\n';

class _Harness {
  _Harness(List<_Reply> replies, {User? user}) : user = user ?? _FakeUser() {
    client = MockClient.streaming((request, body) async {
      requests.add(request as http.Request);
      final reply = replies.removeAt(0);
      return http.StreamedResponse(
        Stream.fromIterable(reply.chunks),
        reply.status,
      );
    });
    api = CompanionApi(client: client, auth: _FakeAuth(this.user));
  }

  final User? user;
  late final MockClient client;
  late final CompanionApi api;
  final requests = <http.Request>[];

  Future<List<CompanionEvent>> chat([String text = 'hello']) =>
      api.chat([ChatTurn('user', text)]).toList();
}

void main() {
  test('signed out: fails with "unauthenticated" and sends nothing', () async {
    final client = MockClient((_) async => fail('no request expected'));
    final api = CompanionApi(client: client, auth: _FakeAuth(null));
    final events = await api.chat([const ChatTurn('user', 'hi')]).toList();
    expect(events.single, isA<FailureEvent>());
    expect((events.single as FailureEvent).code, 'unauthenticated');
  });

  test(
    'sends the token and turns, parses frames split across chunks',
    () async {
      final wire =
          _frame('risk', {'level': 'none', 'help': null}) +
          _frame('model', {'name': 'gemini-test'}) +
          _frame('delta', {'text': 'Namaste 🙏 '}) +
          _frame('delta', {'text': 'I hear you.'}) +
          _frame('done', {'level': 'none'});
      // Split the raw bytes every 7 bytes, so chunk edges land mid-line and
      // inside the 4-byte emoji.
      final bytes = utf8.encode(wire);
      final chunks = <List<int>>[
        for (var i = 0; i < bytes.length; i += 7)
          bytes.sublist(i, i + 7 > bytes.length ? bytes.length : i + 7),
      ];
      final h = _Harness([_Reply(200, chunks)]);

      final events = await h.chat('rough day');

      final req = h.requests.single;
      expect(req.method, 'POST');
      expect(req.url.path, '/v1/chat');
      expect(req.headers['authorization'], 'Bearer old-token');
      expect(req.headers['accept'], 'text/event-stream');
      expect(jsonDecode(req.body), {
        'messages': [
          {'role': 'user', 'text': 'rough day'},
        ],
      });

      expect(events.map((e) => e.runtimeType).toList(), [
        RiskEvent,
        ModelEvent,
        DeltaEvent,
        DeltaEvent,
        DoneEvent,
      ]);
      final text = events.whereType<DeltaEvent>().map((d) => d.text).join();
      expect(text, 'Namaste 🙏 I hear you.');
    },
  );

  test('a check-in summary travels as context', () async {
    final h = _Harness([
      _sse(200, [
        _frame('done', {'level': 'none'}),
      ]),
    ]);
    await h.api.chat(const [
      ChatTurn('user', 'hi'),
    ], summary: 'mood low 3 of 7 days').toList();
    expect(jsonDecode(h.requests.single.body)['context'], {
      'summary': 'mood low 3 of 7 days',
    });
  });

  test("the phone's clock travels as context", () async {
    final h = _Harness([
      _sse(200, [
        _frame('done', {'level': 'none'}),
      ]),
    ]);
    // Monday 14 December 2026, 23:34.
    await h.api.chat(const [
      ChatTurn('user', 'hi'),
    ], localTime: DateTime(2026, 12, 14, 23, 34)).toList();
    expect(jsonDecode(h.requests.single.body)['context'], {
      'local': {'hour': 23, 'minute': 34, 'weekday': 1},
    });
  });

  test('401 forces one token refresh and retries once', () async {
    final user = _FakeUser();
    final h = _Harness([
      _sse(401, ['{"error":{"code":"unauthenticated","message":"x"}}']),
      _sse(200, [
        _frame('delta', {'text': 'ok'}),
        _frame('done', {}),
      ]),
    ], user: user);

    final events = await h.chat();

    expect(user.forced, [false, true]);
    expect(h.requests, hasLength(2));
    expect(h.requests.last.headers['authorization'], 'Bearer fresh-token');
    expect(events.last, isA<DoneEvent>());
  });

  test('403 refreshes the token once, then succeeds', () async {
    final user = _FakeUser();
    final h = _Harness([
      _sse(403, ['{"error":{"code":"email_not_verified","message":"x"}}']),
      _sse(200, [
        _frame('delta', {'text': 'ok'}),
        _frame('done', {}),
      ]),
    ], user: user);

    final events = await h.chat();

    expect(user.forced, [false, true]);
    expect(events.last, isA<DoneEvent>());
  });

  test('a 403 that stays 403 reaches the UI with its code', () async {
    final body = '{"error":{"code":"email_not_verified","message":"Verify."}}';
    final h = _Harness([_sse(403, [body]), _sse(403, [body])]);
    final failure = (await h.chat()).single as FailureEvent;
    expect(failure.code, 'email_not_verified');
    expect(failure.message, 'Verify.');
  });

  test(
    'server error JSON becomes a FailureEvent with its code and message',
    () async {
      final h = _Harness([
        _sse(429, [
          jsonEncode({
            'error': {
              'code': 'quota_exceeded',
              'message': "You've reached today's limit of 40.",
            },
          }),
        ]),
      ]);
      final events = await h.chat();
      final failure = events.single as FailureEvent;
      expect(failure.code, 'quota_exceeded');
      expect(failure.message, "You've reached today's limit of 40.");
    },
  );

  test('a non-JSON error body is never shown to the user', () async {
    final h = _Harness([
      _sse(502, ['<html>Bad gateway: upstream stack trace</html>']),
    ]);
    final failure = (await h.chat()).single as FailureEvent;
    expect(failure.code, 'http_502');
    expect(failure.message, isNot(contains('stack trace')));
  });

  test('a stream that ends without "done" reports stream_failed', () async {
    final h = _Harness([
      _sse(200, [
        _frame('delta', {'text': 'half a sen'}),
      ]),
    ]);
    final events = await h.chat();
    expect(events.first, isA<DeltaEvent>());
    expect((events.last as FailureEvent).code, 'stream_failed');
  });

  test('a server "error" event ends the reply as a failure', () async {
    final h = _Harness([
      _sse(200, [
        _frame('error', {'code': 'model_unavailable', 'message': 'busy'}),
      ]),
    ]);
    final events = await h.chat();
    expect(events, hasLength(1));
    expect((events.single as FailureEvent).code, 'model_unavailable');
  });

  test('no network maps to "offline"', () async {
    final client = MockClient.streaming(
      (_, __) async => throw const SocketException('no route'),
    );
    final api = CompanionApi(client: client, auth: _FakeAuth(_FakeUser()));
    final events = await api.chat([const ChatTurn('user', 'hi')]).toList();
    expect((events.single as FailureEvent).code, 'offline');
  });
}
