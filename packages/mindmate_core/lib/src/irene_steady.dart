/// Steady mode on the phone: Irene's replies when no language model can be
/// reached, written ahead of time in shared/irene/responses.json. The same
/// algorithm runs on the server (backend/src/companion/steady.ts), and
/// shared/irene/cases.json holds both to exactly the same answers.
library;

import 'safety_rules.dart';

enum SteadyLang { en, hi, hinglish }

class SteadyTurn {
  const SteadyTurn(this.role, this.text);
  final String role; // 'user' | 'assistant'
  final String text;
}

class SteadySituation {
  const SteadySituation({
    required this.id,
    required this.group,
    required this.keys,
    required this.replies,
    this.maxWords,
  });

  final String id;
  final String group;
  final List<String> keys;

  /// Only matches messages up to this many words (greetings, "ok", "thanks").
  final int? maxWords;
  final Map<SteadyLang, List<String>> replies;
}

class SteadyReply {
  const SteadyReply(this.text, this.situation, this.lang);
  final String text;

  /// Matched situation id, or null when the open question was used.
  final String? situation;
  final SteadyLang lang;
}

class SteadyBank {
  SteadyBank({
    required this.crisisReply,
    required this.hinglishMarkers,
    required this.openQuestion,
    required this.situations,
  });

  factory SteadyBank.fromJson(Map<String, dynamic> json) {
    List<String> strings(Object? v) =>
        (v as List? ?? const []).map((e) => e as String).toList();
    Map<SteadyLang, List<String>> byLang(Map<String, dynamic> m) => {
      for (final lang in SteadyLang.values) lang: strings(m[lang.name]),
    };
    return SteadyBank(
      crisisReply: json['crisisReply'] as String,
      hinglishMarkers: strings(json['hinglishMarkers']),
      openQuestion: byLang(json['openQuestion'] as Map<String, dynamic>),
      situations: [
        for (final s in json['situations'] as List)
          SteadySituation(
            id: s['id'] as String,
            group: s['group'] as String,
            keys: strings(s['keys']),
            maxWords: s['maxWords'] as int?,
            replies: byLang(s['replies'] as Map<String, dynamic>),
          ),
      ],
    );
  }

  /// The fixed reply for a crisis message; the same words as the server's.
  final String crisisReply;

  final List<String> hinglishMarkers;
  final Map<SteadyLang, List<String>> openQuestion;
  final List<SteadySituation> situations;

  /// Score needed for a situation to answer; below it the open question is used.
  static const minScore = 1.0;

  /// Weight of the person's two previous messages when the latest is vague.
  static const historyWeight = 0.4;

  static final _devanagari = RegExp('[ऀ-ॿ]');

  SteadyLang detectLang(String text) {
    if (_devanagari.hasMatch(text)) return SteadyLang.hi;
    final t = SafetyRules.normalise(text);
    final hits = hinglishMarkers.where((m) => t.contains(' $m ')).length;
    return hits >= 1 ? SteadyLang.hinglish : SteadyLang.en;
  }

  static int wordCount(String text) {
    final t = SafetyRules.normalise(text).trim();
    return t.isEmpty ? 0 : t.split(' ').length;
  }

  static double _keyScore(String t, String key) {
    final k = SafetyRules.normalise(key).trim();
    if (k.isEmpty || !t.contains(' $k ')) return 0;
    return 1 + 0.5 * (k.split(' ').length - 1);
  }

  static double score(
    SteadySituation s,
    String current,
    List<String> previous,
  ) {
    if (s.maxWords != null && wordCount(current) > s.maxWords!) return 0;
    final now = SafetyRules.normalise(current);
    final before = previous.map(SafetyRules.normalise).toList();
    var total = 0.0;
    for (final key in s.keys) {
      total += _keyScore(now, key);
      for (final p in before) {
        total += historyWeight * _keyScore(p, key);
      }
    }
    return total;
  }

  /// Best situation for the last user message, or null when nothing fits
  /// well. The latest message leads: earlier messages only count when the
  /// latest one matches nothing on its own, and then at a lower weight.
  SteadySituation? match(List<SteadyTurn> turns) {
    final users = [
      for (final t in turns)
        if (t.role == 'user') t.text,
    ];
    final current = users.isEmpty ? '' : users.last;
    final start = users.length > 3 ? users.length - 3 : 0;
    final previous =
        users.length < 2
            ? const <String>[]
            : users.sublist(start, users.length - 1);
    return _best((s) => score(s, current, const [])) ??
        _best((s) => score(s, current, previous));
  }

  SteadySituation? _best(double Function(SteadySituation) scoreOf) {
    SteadySituation? top;
    var topScore = 0.0;
    for (final s in situations) {
      final v = scoreOf(s);
      if (v > topScore) {
        top = s;
        topScore = v;
      }
    }
    return topScore >= minScore ? top : null;
  }

  /// Small stable hash (FNV-1a over code points), the same as the server's.
  static int stableHash(String text) {
    var h = 0x811c9dc5;
    for (final cp in text.runes) {
      h ^= cp;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  /// Picks a variant not yet said in this conversation, when there is one.
  static String pick(
    List<String> options,
    List<SteadyTurn> turns,
    String seed,
  ) {
    final said = {
      for (final t in turns)
        if (t.role == 'assistant') t.text.trim(),
    };
    final fresh = options.where((o) => !said.contains(o.trim())).toList();
    final pool = fresh.isNotEmpty ? fresh : options;
    return pool[stableHash(seed) % pool.length];
  }

  SteadyReply reply(List<SteadyTurn> turns) {
    var last = '';
    for (final t in turns.reversed) {
      if (t.role == 'user') {
        last = t.text;
        break;
      }
    }
    final lang = detectLang(last);
    final situation = match(turns);
    final options =
        situation == null
            ? openQuestion[lang]!
            : (situation.replies[lang]?.isNotEmpty ?? false)
            ? situation.replies[lang]!
            : situation.replies[SteadyLang.en]!;
    return SteadyReply(pick(options, turns, last), situation?.id, lang);
  }
}
