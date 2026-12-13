import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

List<CompanionEvent> parseAll(List<String> chunks) {
  final p = SseParser();
  return [
    for (final c in chunks)
      for (final f in p.add(c))
        if (CompanionEvent.fromFrame(f) case final e?) e,
  ];
}

void main() {
  test('a suggest frame carries the step id; an empty one is ignored', () {
    final events = parseAll([
      'event: suggest\ndata: {"id":"cant_sleep","kind":"moment"}\n\n',
      'event: suggest\ndata: {}\n\n',
    ]);
    expect(events, hasLength(1));
    expect((events.single as SuggestEvent).id, 'cant_sleep');
  });

  group('SseParser', () {
    test('parses a frame split across chunks at any point', () {
      const wire =
          'event: delta\ndata: {"text":"Hel"}\n\nevent: delta\ndata: {"text":"lo"}\n\n';
      for (var cut = 1; cut < wire.length; cut++) {
        final events = parseAll([wire.substring(0, cut), wire.substring(cut)]);
        expect(
          events.map((e) => (e as DeltaEvent).text).join(),
          'Hello',
          reason: 'cut at $cut',
        );
      }
    });

    test('handles CRLF, comments and multi-line data', () {
      final p = SseParser();
      final frames = p.add(
        ': keep-alive\r\nevent: x\r\ndata: a\r\ndata: b\r\n\r\n',
      );
      expect(frames, hasLength(1));
      expect(frames.single.event, 'x');
      expect(frames.single.data, 'a\nb');
    });

    test('a frame without a blank line is held back', () {
      final p = SseParser();
      expect(p.add('event: done\ndata: {}\n'), isEmpty);
      expect(p.add('\n'), hasLength(1));
    });
  });

  group('CompanionEvent', () {
    test('maps the full backend sequence', () {
      final events = parseAll([
        'event: risk\ndata: {"level":"elevated","layers":{},"help":{"name":"Tele-MANAS","phone":"14416","note":"n"}}\n\n',
        'event: model\ndata: {"name":"gemini-3.5-flash-lite"}\n\n',
        'event: delta\ndata: {"text":"I hear you."}\n\n',
        'event: retract\ndata: {"text":"Let me try that again."}\n\n',
        'event: done\ndata: {"level":"elevated"}\n\n',
      ]);
      final risk = events[0] as RiskEvent;
      expect(risk.level, RiskLevel.elevated);
      expect(risk.help!.phone, '14416');
      expect((events[1] as ModelEvent).name, 'gemini-3.5-flash-lite');
      expect((events[2] as DeltaEvent).text, 'I hear you.');
      expect((events[3] as RetractEvent).text, 'Let me try that again.');
      expect((events[4] as DoneEvent).level, RiskLevel.elevated);
    });

    test('risk with no help line and crisis level', () {
      final e = parseAll([
        'event: risk\ndata: {"level":"crisis","help":null}\n\n',
      ]);
      expect((e.single as RiskEvent).level, RiskLevel.crisis);
      expect((e.single as RiskEvent).help, isNull);
    });

    test('error events keep a stable code and a user message', () {
      final e = parseAll([
        'event: error\ndata: {"code":"model_unavailable","message":"busy"}\n\n',
      ]);
      final f = e.single as FailureEvent;
      expect(f.code, 'model_unavailable');
      expect(f.message, 'busy');
    });

    test('unknown events and bad JSON do not throw', () {
      final e = parseAll([
        'event: future_thing\ndata: {}\n\n',
        'event: delta\ndata: not-json\n\n',
      ]);
      expect(e, hasLength(1));
      expect((e.single as DeltaEvent).text, '');
    });
  });
  group('timing', () {
    test('parses server steps and the total', () {
      final e = parseAll([
        'event: timing\ndata: {"steps":{"auth":12,"guard_in":430.6,"x":"no"},"total":900}\n\n',
      ]);
      final t = e.single as TimingEvent;
      expect(t.steps, {'auth': 12, 'guard_in': 431});
      expect(t.totalMs, 900);
    });

    test('bad timing data becomes an empty event, not an error', () {
      final e = parseAll(['event: timing\ndata: not-json\n\n']);
      final t = e.single as TimingEvent;
      expect(t.steps, isEmpty);
      expect(t.totalMs, 0);
    });

    test('formats one readable line without any message text', () {
      final line = formatChatTiming(
        firstEventMs: 800,
        firstDeltaMs: 6200,
        doneMs: 7400,
        server: const TimingEvent(
          steps: {'auth': 12, 'guard_in': 430},
          totalMs: 7000,
        ),
      );
      expect(
        line,
        'MM_TIMING first_event=800ms first_delta=6200ms done=7400ms '
        'server_total=7000ms server[auth=12 guard_in=430]',
      );
    });

    test('missing pieces show a dash', () {
      expect(
        formatChatTiming(),
        'MM_TIMING first_event=- first_delta=- done=- server_total=- server[-]',
      );
    });
  });
}
