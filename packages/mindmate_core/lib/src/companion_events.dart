import 'dart:convert';

import 'safety_rules.dart';

/// One server-sent event as it arrives on the wire.
class SseFrame {
  const SseFrame(this.event, this.data);
  final String event;
  final String data;
}

/// Incremental parser for `text/event-stream`.
///
/// Network chunks split anywhere (mid-line, mid-character after decoding is
/// handled by the caller's UTF-8 decoder), so the parser buffers until a
/// blank line closes the frame. Follows the SSE spec for the parts the
/// backend uses: `event:`, multi-line `data:`, comments, CRLF or LF.
class SseParser {
  final _buffer = StringBuffer();
  String _event = 'message';
  final _data = <String>[];

  /// Feed decoded text; returns every frame completed by this chunk.
  List<SseFrame> add(String chunk) {
    _buffer.write(chunk);
    final text = _buffer.toString();
    final frames = <SseFrame>[];
    var start = 0;
    while (true) {
      final nl = text.indexOf('\n', start);
      if (nl < 0) break;
      var line = text.substring(start, nl);
      if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
      start = nl + 1;
      final frame = _line(line);
      if (frame != null) frames.add(frame);
    }
    _buffer
      ..clear()
      ..write(text.substring(start));
    return frames;
  }

  SseFrame? _line(String line) {
    if (line.isEmpty) {
      if (_data.isEmpty) {
        _event = 'message';
        return null;
      }
      final frame = SseFrame(_event, _data.join('\n'));
      _event = 'message';
      _data.clear();
      return frame;
    }
    if (line.startsWith(':')) return null; // comment / keep-alive
    final colon = line.indexOf(':');
    final field = colon < 0 ? line : line.substring(0, colon);
    var value = colon < 0 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    if (field == 'event') _event = value;
    if (field == 'data') _data.add(value);
    return null;
  }
}

/// Crisis line shown with any risk above none.
class HelpLine {
  const HelpLine({required this.name, required this.phone, this.note = ''});
  final String name;
  final String phone;
  final String note;

  /// Used when the server can't be reached but on-device rules flag risk.
  static const teleManas = HelpLine(
    name: 'Tele-MANAS',
    phone: '14416',
    note: 'Free, confidential, 24x7, run by the Government of India',
  );
}

/// Typed events from `POST /v1/chat`.
sealed class CompanionEvent {
  const CompanionEvent();

  /// Maps a wire frame to an event; unknown events return null and are
  /// ignored, so the server can add events without breaking old apps.
  static CompanionEvent? fromFrame(SseFrame f) {
    Map<String, dynamic> json() {
      try {
        final v = jsonDecode(f.data);
        return v is Map<String, dynamic> ? v : const {};
      } catch (_) {
        return const {};
      }
    }

    switch (f.event) {
      case 'risk':
        final j = json();
        final h = j['help'];
        return RiskEvent(
          _level(j['level']),
          h is Map
              ? HelpLine(
                name: '${h['name'] ?? ''}',
                phone: '${h['phone'] ?? ''}',
                note: '${h['note'] ?? ''}',
              )
              : null,
        );
      case 'model':
        return ModelEvent('${json()['name'] ?? ''}');
      case 'delta':
        return DeltaEvent('${json()['text'] ?? ''}');
      case 'retract':
        return RetractEvent('${json()['text'] ?? ''}');
      case 'error':
        final j = json();
        return FailureEvent(
          '${j['code'] ?? 'stream_failed'}',
          '${j['message'] ?? 'Something went wrong. Try again.'}',
        );
      case 'timing':
        final j = json();
        final raw = j['steps'];
        return TimingEvent(
          steps: {
            if (raw is Map)
              for (final e in raw.entries)
                if (e.value is num) '${e.key}': (e.value as num).round(),
          },
          totalMs: j['total'] is num ? (j['total'] as num).round() : 0,
        );
      case 'suggest':
        final id = json()['id'];
        return id is String && id.isNotEmpty ? SuggestEvent(id) : null;
      case 'done':
        return DoneEvent(_level(json()['level']));
    }
    return null;
  }

  static RiskLevel _level(Object? v) => switch (v) {
    'crisis' => RiskLevel.crisis,
    'elevated' => RiskLevel.elevated,
    _ => RiskLevel.none,
  };
}

/// Sent first: how risky the user's message looked, and where to get help.
class RiskEvent extends CompanionEvent {
  const RiskEvent(this.level, this.help);
  final RiskLevel level;
  final HelpLine? help;
}

/// Which model (or the fixed safety script) is answering.
class ModelEvent extends CompanionEvent {
  const ModelEvent(this.name);
  final String name;
}

/// A piece of the reply to append.
class DeltaEvent extends CompanionEvent {
  const DeltaEvent(this.text);
  final String text;
}

/// The finished reply failed the safety check: replace it with [text].
class RetractEvent extends CompanionEvent {
  const RetractEvent(this.text);
  final String text;
}

/// One small step from the app that Irene offers with this reply: the id
/// of a moment or practice. The server only sends ids it offered the model.
class SuggestEvent extends CompanionEvent {
  const SuggestEvent(this.id);
  final String id;
}

/// The reply could not be produced. [code] is stable; [message] is for users.
class FailureEvent extends CompanionEvent {
  const FailureEvent(this.code, this.message);
  final String code;
  final String message;
}

/// How long each server step took, in milliseconds (step names only, never
/// text). Sent just before [DoneEvent] so slow replies can be explained.
class TimingEvent extends CompanionEvent {
  const TimingEvent({required this.steps, required this.totalMs});
  final Map<String, int> steps;
  final int totalMs;
}

/// One line that says where a reply's time went: the phone's stopwatch
/// (since the Send tap) next to the server's own steps. Contains no text
/// from the conversation.
String formatChatTiming({
  int? firstEventMs,
  int? firstDeltaMs,
  int? doneMs,
  TimingEvent? server,
}) {
  String ms(int? v) => v == null ? '-' : '${v}ms';
  final steps =
      server == null || server.steps.isEmpty
          ? '-'
          : server.steps.entries.map((e) => '${e.key}=${e.value}').join(' ');
  final total = server == null ? '-' : '${server.totalMs}ms';
  return 'MM_TIMING first_event=${ms(firstEventMs)} '
      'first_delta=${ms(firstDeltaMs)} done=${ms(doneMs)} '
      'server_total=$total server[$steps]';
}

/// The reply is complete.
class DoneEvent extends CompanionEvent {
  const DoneEvent(this.level);
  final RiskLevel level;
}
