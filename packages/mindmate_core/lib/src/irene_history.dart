/// Irene's chat history: one ongoing conversation that the dock opens, the
/// conversations before it, and the rules for what of it Irene is shown.
///
/// Everything here is plain data so it can be kept in a file on the phone,
/// mirrored to the account, and tested without Flutter.
library;

import 'safety_rules.dart';

/// One message, as kept.
class IreneEntry {
  IreneEntry({
    required this.id,
    required this.role,
    required this.text,
    required this.at,
    this.risk = RiskLevel.none,
    this.deleted = false,
    this.suggest,
    this.outcome,
  });

  final String id;
  final String role; // 'user' | 'assistant'
  final String text;
  final DateTime at;
  final RiskLevel risk;

  /// The person deleted this message. Only a marker is kept, so the
  /// conversation keeps its order; the words are gone.
  final bool deleted;

  /// The step Irene offered with this reply (a moment or practice id).
  final String? suggest;

  /// What happened with the suggested step, once the person came back:
  /// `better`, `same`, `worse`, `finished` (no answer) or `left` (stopped
  /// before the end).
  String? outcome;

  bool get isUser => role == 'user';

  /// This message with its words removed.
  IreneEntry tombstone() =>
      IreneEntry(id: id, role: role, text: '', at: at, deleted: true);

  Map<String, Object?> toJson() => {
    'id': id,
    'role': role,
    'text': text,
    'at': at.millisecondsSinceEpoch,
    'risk': risk.name,
    if (deleted) 'deleted': true,
    if (suggest != null) 'suggest': suggest,
    if (outcome != null) 'outcome': outcome,
  };

  static IreneEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'], role = raw['role'], text = raw['text'];
    final at = raw['at'];
    if (id is! String || text is! String || at is! int) return null;
    if (role != 'user' && role != 'assistant') return null;
    return IreneEntry(
      id: id,
      role: role as String,
      text: text,
      at: DateTime.fromMillisecondsSinceEpoch(at),
      risk: RiskLevel.values.firstWhere(
        (r) => r.name == raw['risk'],
        orElse: () => RiskLevel.none,
      ),
      deleted: raw['deleted'] == true,
      suggest: raw['suggest'] is String ? raw['suggest'] as String : null,
      outcome: raw['outcome'] is String ? raw['outcome'] as String : null,
    );
  }
}

/// One conversation. A conversation about a page from Write it down keeps
/// that page with it, so it can be continued later.
class IreneConversation {
  IreneConversation({
    required this.id,
    required this.startedAt,
    DateTime? updatedAt,
    this.topicTitle,
    this.topicText,
    List<IreneEntry>? entries,
  }) : updatedAt = updatedAt ?? startedAt,
       entries = entries ?? [];

  final String id;
  final DateTime startedAt;
  DateTime updatedAt;
  final String? topicTitle;
  final String? topicText;
  final List<IreneEntry> entries;

  bool get hasTopic => topicText != null && topicText!.trim().isNotEmpty;

  /// No message with words in it.
  bool get isEmpty => entries.every((e) => e.deleted);

  /// The first thing the person said, on one line, for the Past chats list.
  String get preview {
    final kept = entries.where((e) => !e.deleted);
    final first = kept.where((e) => e.isUser).firstOrNull ?? kept.firstOrNull;
    if (first == null) return '';
    final line = first.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    return line.length > 90 ? '${line.substring(0, 89).trimRight()}…' : line;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'startedAt': startedAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    if (topicTitle != null) 'topicTitle': topicTitle,
    if (topicText != null) 'topicText': topicText,
    'entries': [for (final e in entries) e.toJson()],
  };

  static IreneConversation? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'],
        started = raw['startedAt'],
        updated = raw['updatedAt'];
    if (id is! String || started is! int) return null;
    final list = raw['entries'];
    return IreneConversation(
      id: id,
      startedAt: DateTime.fromMillisecondsSinceEpoch(started),
      updatedAt:
          updated is int ? DateTime.fromMillisecondsSinceEpoch(updated) : null,
      topicTitle:
          raw['topicTitle'] is String ? raw['topicTitle'] as String : null,
      topicText: raw['topicText'] is String ? raw['topicText'] as String : null,
      entries: [
        if (list is List)
          for (final e in list)
            if (IreneEntry.fromJson(e) case final entry?) entry,
      ],
    );
  }
}

/// Every conversation with Irene on this account, newest first, and which
/// one the dock opens.
class IreneArchive {
  IreneArchive({this.currentId, List<IreneConversation>? conversations})
    : conversations = conversations ?? [];

  /// Kept on the phone; older ones are dropped first.
  static const maxConversations = 100;

  /// Per conversation; the oldest messages are dropped first.
  static const maxEntries = 800;

  /// The ongoing conversation the dock opens; null after "Start fresh" until
  /// the next message.
  String? currentId;
  final List<IreneConversation> conversations;

  IreneConversation? byId(String id) =>
      conversations.where((c) => c.id == id).firstOrNull;

  IreneConversation? get current => currentId == null ? null : byId(currentId!);

  /// The conversation to show: [id] if given; otherwise the one about this
  /// page if [topicText] is given; otherwise the ongoing one. A new one is
  /// made when none fits, and kept only once its first message is recorded.
  IreneConversation open({
    String? id,
    String? topicTitle,
    String? topicText,
    required DateTime now,
    required String Function() newId,
  }) {
    if (id != null) {
      final found = byId(id);
      if (found != null) return found;
    }
    if (topicText != null && topicText.trim().isNotEmpty) {
      final same =
          conversations.where((c) => c.topicText == topicText).firstOrNull;
      return same ??
          IreneConversation(
            id: newId(),
            startedAt: now,
            topicTitle: topicTitle,
            topicText: topicText,
          );
    }
    return current ?? IreneConversation(id: newId(), startedAt: now);
  }

  /// Adds [entry] to [conversation]. Talking in a conversation without a
  /// page makes it the ongoing one again.
  void record(IreneConversation conversation, IreneEntry entry) {
    conversation.entries.add(entry);
    if (conversation.entries.length > maxEntries) {
      conversation.entries.removeRange(
        0,
        conversation.entries.length - maxEntries,
      );
    }
    conversation.updatedAt = entry.at;
    conversations.remove(conversation);
    conversations.insert(0, conversation);
    if (!conversation.hasTopic) currentId = conversation.id;
    if (conversations.length > maxConversations) {
      conversations.removeRange(maxConversations, conversations.length);
    }
  }

  /// Ends the ongoing conversation; it stays in Past chats.
  void startFresh() => currentId = null;

  /// Takes the messages with these ids out of [conversation]; returns the
  /// ids that were there. The conversation stays, even when it is left
  /// empty, so the next message goes into it.
  List<String> removeEntries(IreneConversation conversation, Set<String> ids) {
    final gone = [
      for (final e in conversation.entries)
        if (ids.contains(e.id)) e.id,
    ];
    conversation.entries.removeWhere((e) => ids.contains(e.id));
    if (conversation.entries.isNotEmpty) {
      conversation.updatedAt = conversation.entries.last.at;
    }
    return gone;
  }

  /// Records how a suggested step went.
  void setOutcome(IreneConversation conversation, String id, String outcome) {
    for (final e in conversation.entries) {
      if (e.id == id) e.outcome = outcome;
    }
  }

  /// Deletes the words of these messages but keeps a marker in their place,
  /// so what was said before and after still reads in order. Returns the
  /// ids that were deleted.
  List<String> markDeleted(IreneConversation conversation, Set<String> ids) {
    final gone = <String>[];
    for (var i = 0; i < conversation.entries.length; i++) {
      final e = conversation.entries[i];
      if (ids.contains(e.id) && !e.deleted) {
        conversation.entries[i] = e.tombstone();
        gone.add(e.id);
      }
    }
    return gone;
  }

  void remove(String id) {
    conversations.removeWhere((c) => c.id == id);
    if (currentId == id) currentId = null;
  }

  void clear() {
    conversations.clear();
    currentId = null;
  }

  /// Conversations other than [exceptId], newest first.
  List<IreneConversation> past({String? exceptId}) => [
    for (final c in conversations)
      if (c.id != exceptId && !c.isEmpty) c,
  ];

  Map<String, Object?> toJson() => {
    'version': 1,
    'currentId': currentId,
    'conversations': [for (final c in conversations) c.toJson()],
  };

  static IreneArchive fromJson(Object? raw) {
    if (raw is! Map) return IreneArchive();
    final list = raw['conversations'];
    final all = [
      if (list is List)
        for (final c in list)
          if (IreneConversation.fromJson(c) case final conversation?)
            conversation,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final current = raw['currentId'];
    return IreneArchive(
      currentId:
          current is String && all.any((c) => c.id == current) ? current : null,
      conversations: all,
    );
  }
}

/// What Irene is shown of a conversation: the last [maxTurns] messages from
/// the last [window], starting with something the person said. Older
/// messages stay on screen but are not sent, so Irene does not bring up
/// last week at the wrong moment.
List<IreneEntry> ireneContextEntries(
  IreneConversation conversation,
  DateTime now, {
  int maxTurns = 16,
  Duration window = const Duration(hours: 36),
}) {
  final since = now.subtract(window);
  var recent = [
    for (final e in conversation.entries)
      if (!e.at.isBefore(since) && e.text.trim().isNotEmpty) e,
  ];
  if (recent.length > maxTurns) {
    recent = recent.sublist(recent.length - maxTurns);
  }
  while (recent.isNotEmpty && !recent.first.isUser) {
    recent = recent.sublist(1);
  }
  return recent;
}

/// The steps already offered in [conversation], so none is offered twice.
List<String> ireneShownSuggestions(IreneConversation conversation) => [
  for (final e in conversation.entries)
    if (e.suggest != null && !e.deleted) e.suggest!,
];

/// The step the person was last offered, and how it went, if it is the
/// latest thing Irene said: what to tell her with the next message, and
/// when to show the follow-up choices.
IreneEntry? ireneStepBack(IreneConversation conversation) {
  final last = conversation.entries.where((e) => !e.deleted).lastOrNull;
  return last != null &&
          !last.isUser &&
          last.suggest != null &&
          last.outcome != null
      ? last
      : null;
}

/// What they may tap after a step, written as things a person would say.
/// Nothing is asked of them; each is a way to carry on.
List<String> ireneFollowUps(String? outcome, {String? stepId}) {
  final first = switch (stepId) {
    'cant_sleep' || 'wind_down' || 'slow_breathing' => 'I feel a bit sleepier',
    'journal' => 'Writing it down helped',
    'panic' || 'calm_sigh' || 'box_breathing' => 'My breathing feels slower',
    'angry' => 'The anger has eased a bit',
    _ => 'I feel a little calmer',
  };
  return switch (outcome) {
    'better' => [
      first,
      'Better, but something is still on my mind',
      "I'd like to talk",
    ],
    'same' => [
      'Not much changed',
      'Something else is bothering me',
      'Can we try something different?',
    ],
    'worse' => [
      "It's still hard",
      'I feel worse than before',
      "I'd like to talk about it",
    ],
    'left' => [
      "I couldn't finish it",
      "It wasn't helping",
      "Not now, let's just talk",
    ],
    _ => [first, 'Not much changed', 'Something else is bothering me'],
  };
}

/// Whole hours since the last message when the person comes back after
/// [gap] or more; null otherwise or when there is nothing before.
int? ireneReturningHours(
  IreneConversation conversation,
  DateTime now, {
  Duration gap = const Duration(hours: 6),
}) {
  if (conversation.entries.isEmpty) return null;
  final since = now.difference(conversation.entries.last.at);
  return since >= gap ? since.inHours : null;
}

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

int _daysBack(DateTime day, DateTime today) {
  final d = DateTime.utc(day.year, day.month, day.day);
  final t = DateTime.utc(today.year, today.month, today.day);
  return t.difference(d).inDays;
}

/// The date alone, like "9 Dec", with the year once it is not this year.
String ireneDate(DateTime day, DateTime today) {
  final short = '${day.day} ${_months[day.month - 1]}';
  return day.year == today.year ? short : '$short ${day.year}';
}

/// The divider above a day's messages. The last week reads Today,
/// Yesterday, or the weekday, each with its date; older days read like
/// "Tue, 1 Dec" (with the year once it is not this year).
String ireneDayLabel(DateTime day, DateTime today) {
  final back = _daysBack(day, today);
  final date = ireneDate(day, today);
  if (back == 0) return 'Today · $date';
  if (back == 1) return 'Yesterday · $date';
  if (back > 1 && back < 7) return '${_weekdays[day.weekday - 1]} · $date';
  return '${_weekdays[day.weekday - 1].substring(0, 3)}, $date';
}

/// Where a chat was last touched, for the list of past chats: the day with
/// its date and the clock time, like "Wed, 9 Dec · 8:22 pm".
String ireneWhen(DateTime at, DateTime today) {
  final back = _daysBack(at, today);
  final date = ireneDate(at, today);
  final day = switch (back) {
    0 => 'Today, $date',
    1 => 'Yesterday, $date',
    _ => '${_weekdays[at.weekday - 1].substring(0, 3)}, $date',
  };
  return '$day · ${ireneClock(at)}';
}

/// What a tapped message shows: its date and time, like "9 Dec, 8:22 pm".
String ireneStamp(DateTime at, DateTime today) =>
    '${ireneDate(at, today)}, ${ireneClock(at)}';

/// Whether two moments fall on the same calendar day.
bool ireneSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// The clock time of a message, like "8:22 pm".
String ireneClock(DateTime at) {
  final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final m = at.minute.toString().padLeft(2, '0');
  return '$h:$m ${at.hour < 12 ? 'am' : 'pm'}';
}
