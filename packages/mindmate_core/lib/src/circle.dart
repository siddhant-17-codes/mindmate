/// "Check on me": the people someone trusts, and the message they can send
/// them. MindMate never contacts anyone by itself; the person sends the
/// message from their own WhatsApp or SMS app.
library;

import 'checkin.dart';

/// The most people in the circle.
const circleMax = 5;

/// The longest message. The database rule allows the same.
const circleMessageMax = 280;

const defaultCircleMessage =
    "Hey, I'm having a rough week. Could you call me when you're free?";

/// Ready-made messages that greet [name]. Each is short and asks for one
/// simple thing.
List<String> circleTemplates(String name) {
  final hi = name.trim().isEmpty ? 'Hi' : 'Hi ${name.trim()}';
  return [
    "$hi, I'm having a rough week. Could you call me when you're free?",
    '$hi, could you check on me today? Even a short call would help.',
    "$hi, I'm not feeling great. Can we talk tonight?",
    "$hi, it's not an emergency, but I'd like some company. Could you "
        'come over or call?',
    '$hi, could you send me a message today? It would help to hear from '
        'you.',
  ];
}

/// The number with all but the last four digits hidden:
/// "+91 •••••• 3210".
String maskPhone(String phone) {
  if (phone.length < 4) return '+$phone';
  final last = phone.substring(phone.length - 4);
  if (phone.startsWith('91') && phone.length == 12) return '+91 •••••• $last';
  return '+•••••• $last';
}

/// The number as the person would type it: ten digits for India, otherwise
/// with + and the country code.
String editablePhone(String phone) =>
    phone.startsWith('91') && phone.length == 12
        ? phone.substring(2)
        : '+$phone';

enum CircleChannel { whatsapp, sms }

extension CircleChannelId on CircleChannel {
  String get id => this == CircleChannel.whatsapp ? 'whatsapp' : 'sms';

  String get label => this == CircleChannel.whatsapp ? 'WhatsApp' : 'SMS';

  static CircleChannel fromId(Object? id) =>
      id == 'sms' ? CircleChannel.sms : CircleChannel.whatsapp;
}

/// A phone number as digits with the country code, or null if it does not
/// look like one. Ten-digit Indian mobile numbers get +91.
String? normalizePhone(String raw) {
  final trimmed = raw.trim();
  final plus = trimmed.startsWith('+');
  var digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (!plus && digits.length == 11 && digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  if (!plus && digits.length == 10 && RegExp(r'^[6-9]').hasMatch(digits)) {
    return '91$digits';
  }
  if (!plus && digits.length == 12 && digits.startsWith('91')) return digits;
  if (plus && digits.length >= 8 && digits.length <= 15) return digits;
  return null;
}

/// Opens WhatsApp with the message ready to send to [phone].
Uri whatsappUri(String phone, String message) =>
    Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message)}');

/// Opens the SMS app with the message ready to send to [phone].
Uri smsUri(String phone, String message) =>
    Uri.parse('sms:+$phone?body=${Uri.encodeComponent(message)}');

/// One person in the circle.
class CirclePerson {
  const CirclePerson({
    required this.id,
    required this.name,
    required this.phone,
    this.channel = CircleChannel.whatsapp,
    this.message = defaultCircleMessage,
  });

  final String id;
  final String name;

  /// Digits with the country code (see [normalizePhone]).
  final String phone;
  final CircleChannel channel;
  final String message;

  String get initial =>
      name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

  Uri get sendUri =>
      channel == CircleChannel.whatsapp
          ? whatsappUri(phone, message)
          : smsUri(phone, message);

  Map<String, Object> toFields() => {
    'name': name.trim(),
    'channel': channel.id,
    'phone': phone,
    'message': message.trim(),
  };

  static CirclePerson? fromFields(String id, Map<String, Object?> data) {
    final name = data['name'];
    final phone = data['phone'];
    if (name is! String || name.trim().isEmpty || phone is! String) {
      return null;
    }
    final message = data['message'];
    return CirclePerson(
      id: id,
      name: name,
      phone: phone,
      channel: CircleChannelId.fromId(data['channel']),
      message:
          message is String && message.trim().isNotEmpty
              ? message
              : defaultCircleMessage,
    );
  }
}

/// The day number of a `YYYY-MM-DD` day (days since 1970-01-01), the index
/// Early Signal works with.
int dayIndex(String day) {
  final p = day.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]).millisecondsSinceEpoch ~/ 86400000;
}

/// Check-ins as Early Signal wants them: mood by day number.
Map<int, int> moodByDay(List<Checkin> checkins) => {
  for (final c in checkins) dayIndex(c.day): c.mood,
};

/// "4 → 6 → 7" for the last few scores, oldest first.
String scoreTrend(List<int> scores, {int last = 4}) {
  final from = scores.length > last ? scores.length - last : 0;
  return scores.sublist(from).join(' → ');
}
