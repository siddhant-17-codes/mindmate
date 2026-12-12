import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  group('phone numbers', () {
    test('Indian mobiles get +91', () {
      expect(normalizePhone('98765 43210'), '919876543210');
      expect(normalizePhone('098765-43210'), '919876543210');
      expect(normalizePhone('919876543210'), '919876543210');
      expect(normalizePhone('+91 98765 43210'), '919876543210');
    });

    test('other countries need the + and country code', () {
      expect(normalizePhone('+44 7700 900123'), '447700900123');
      expect(normalizePhone('44 7700 900123'), isNull);
    });

    test('junk is refused', () {
      expect(normalizePhone(''), isNull);
      expect(normalizePhone('12345'), isNull);
      expect(normalizePhone('5876543210'), isNull);
    });
  });

  test('send links carry the message, encoded', () {
    const p = CirclePerson(
      id: 'a',
      name: 'Rakesh',
      phone: '919876543210',
      message: 'Call me? 10 mins & tea',
    );
    expect(
      p.sendUri.toString(),
      'https://wa.me/919876543210?text=Call%20me%3F%2010%20mins%20%26%20tea',
    );
    final sms = CirclePerson(
      id: 'a',
      name: 'Rakesh',
      phone: '919876543210',
      channel: CircleChannel.sms,
      message: p.message,
    );
    expect(sms.sendUri.scheme, 'sms');
    expect(sms.sendUri.toString(), startsWith('sms:+919876543210?body=Call'));
  });

  test('a person round-trips through the database fields', () {
    const p = CirclePerson(
      id: 'x',
      name: ' Didi ',
      phone: '919876543210',
      channel: CircleChannel.sms,
    );
    final back = CirclePerson.fromFields('x', p.toFields())!;
    expect(back.name, 'Didi');
    expect(back.channel, CircleChannel.sms);
    expect(back.message, defaultCircleMessage);
    expect(back.initial, 'D');
    expect(CirclePerson.fromFields('y', {'name': '', 'phone': '1'}), isNull);
  });

  test('day numbers are consecutive across months', () {
    expect(dayIndex('2026-12-01') - dayIndex('2026-11-30'), 1);
    expect(dayIndex('1970-01-01'), 0);
    final m = moodByDay(const [
      Checkin(day: '2026-12-11', mood: 2),
      Checkin(day: '2026-12-12', mood: 4),
    ]);
    expect(m[dayIndex('2026-12-12')], 4);
  });

  test('score trend shows the last few, oldest first', () {
    expect(scoreTrend([4, 6, 7]), '4 → 6 → 7');
    expect(scoreTrend([1, 2, 3, 4, 5, 6]), '3 → 4 → 5 → 6');
    expect(scoreTrend([]), '');
  });

  test('templates greet the person and fit the message limit', () {
    final t = circleTemplates('Papa');
    expect(t, hasLength(5));
    for (final m in t) {
      expect(m, startsWith('Hi Papa, '));
      expect(m.length, lessThanOrEqualTo(circleMessageMax));
    }
    expect(circleTemplates(' ').first, startsWith('Hi, '));
  });

  test('numbers are masked and can be edited back', () {
    expect(maskPhone('919876543210'), '+91 •••••• 3210');
    expect(maskPhone('447700900123'), '+•••••• 0123');
    expect(editablePhone('919876543210'), '9876543210');
    expect(editablePhone('447700900123'), '+447700900123');
    expect(normalizePhone(editablePhone('447700900123')), '447700900123');
  });
}
