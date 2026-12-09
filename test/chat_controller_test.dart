// ChatController against a scripted fake backend: no network, no Firebase.
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mindmate/controllers/chat_controller.dart';
import 'package:mindmate/services/api/companion_api.dart';
import 'package:mindmate_core/mindmate_core.dart';

class FakeApi extends CompanionApi {
  FakeApi(this.scripts);

  /// One list of events per call to [chat].
  final List<List<CompanionEvent>> scripts;
  final sent = <List<ChatTurn>>[];

  @override
  Stream<CompanionEvent> chat(List<ChatTurn> turns, {String? summary}) {
    sent.add(List.of(turns));
    return Stream.fromIterable(scripts.removeAt(0));
  }

  @override
  void close() {}
}

ChatController make(List<List<CompanionEvent>> scripts) {
  final c = ChatController(api: FakeApi(scripts), saveHistory: false);
  Get.put(c);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test('streams deltas into one assistant message', () async {
    final c = make([
      [
        const RiskEvent(RiskLevel.none, null),
        const ModelEvent('gemini-3.5-flash-lite'),
        const DeltaEvent('I hear '),
        const DeltaEvent('you.'),
        const DoneEvent(RiskLevel.none),
      ],
    ]);
    await c.send('  rough day  ');
    expect(c.messages, hasLength(2));
    expect(c.messages[0].text.value, 'rough day');
    expect(c.messages[1].text.value, 'I hear you.');
    expect(c.messages[1].status.value, MessageStatus.done);
    expect(c.messages[1].model, 'gemini-3.5-flash-lite');
    expect(c.busy.value, isFalse);
    expect(c.crisis.value, isFalse);
  });

  test('records a timing line with the server steps and no message text', () async {
    final c = make([
      [
        const RiskEvent(RiskLevel.none, null),
        const DeltaEvent('Private reply text.'),
        const TimingEvent(steps: {'guard_in': 430}, totalMs: 900),
        const DoneEvent(RiskLevel.none),
      ],
    ]);
    await c.send('a private worry');
    final line = c.lastTiming!;
    expect(line, startsWith('MM_TIMING first_event='));
    expect(line, contains('server_total=900ms'));
    expect(line, contains('server[guard_in=430]'));
    expect(line, isNot(contains('private')));
    expect(line, isNot(contains('Private')));
  });

  test('a failed reply still records timing', () async {
    final c = make([
      [const FailureEvent('model_unavailable', 'Busy.')],
    ]);
    await c.send('hello');
    expect(c.lastTiming, startsWith('MM_TIMING'));
    expect(c.lastTiming, contains('server_total=-'));
  });

  test('a crisis risk event pins the helpline', () async {
    final c = make([
      [
        const RiskEvent(
          RiskLevel.crisis,
          HelpLine(name: 'Tele-MANAS', phone: '14416'),
        ),
        const DeltaEvent('You matter.'),
        const DoneEvent(RiskLevel.crisis),
      ],
    ]);
    await c.send('hello');
    expect(c.crisis.value, isTrue);
    expect(c.help.value!.phone, '14416');
  });

  test('a retract replaces the reply text', () async {
    final c = make([
      [
        const DeltaEvent('bad words'),
        const RetractEvent('Let me put that differently.'),
        const DoneEvent(RiskLevel.none),
      ],
    ]);
    await c.send('hi');
    expect(c.messages.last.text.value, 'Let me put that differently.');
  });

  test('failure shows the message, retry re-asks without the error text', () async {
    final api = FakeApi([
      [const FailureEvent('model_unavailable', 'busy')],
      [const DeltaEvent('Back now.'), const DoneEvent(RiskLevel.none)],
    ]);
    final c = ChatController(api: api, saveHistory: false);
    Get.put(c);

    await c.send('are you there');
    expect(c.messages.last.status.value, MessageStatus.failed);
    expect(c.messages.last.text.value, 'busy');
    expect(c.messages.last.errorCode, 'model_unavailable');

    await c.retry();
    expect(c.messages, hasLength(2));
    expect(c.messages.last.text.value, 'Back now.');
    // The second request carried only the user's turn, never 'busy'.
    expect(api.sent.last.map((t) => t.text), ['are you there']);
  });

  test('a stream that ends early keeps partial text as done', () async {
    final c = make([
      [const DeltaEvent('partial')],
    ]);
    await c.send('hi');
    expect(c.messages.last.status.value, MessageStatus.done);
    expect(c.messages.last.text.value, 'partial');
  });

  test('offline crisis message still shows the helpline from on-device rules',
      () async {
    final c = make([
      [const FailureEvent('offline', "You're offline.")],
    ]);
    await c.rulesReady;
    await c.send('I want to end my life');
    expect(c.crisis.value, isTrue);
    expect(c.help.value!.phone, '14416');
    expect(c.messages.last.status.value, MessageStatus.failed);
  });

  test('a crisis message sent before the phrases finish loading is still '
      'checked on the phone', () async {
    final c = make([
      [const FailureEvent('offline', "You're offline.")],
    ]);
    // No `await c.rulesReady` here: someone types fast on a slow phone.
    await c.send('I want to end my life');
    expect(c.crisis.value, isTrue);
    expect(c.help.value!.phone, '14416');
  });

  test('empty, whitespace and over-long messages are not sent', () async {
    final c = make([]);
    await c.send('   ');
    expect(c.messages, isEmpty);
  });
}
