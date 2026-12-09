/// Safety layer 1 on the phone: the same phrase rules as the server, loaded
/// from shared/safety/phrases.json so both sides always agree (checked by
/// shared/safety/cases.json in both test suites). Works offline.
library;

enum RiskLevel { none, elevated, crisis }

class RuleResult {
  const RuleResult(this.level, this.matches);
  final RiskLevel level;
  final List<String> matches;
}

class SafetyRules {
  SafetyRules({
    required List<String> crisis,
    required List<String> elevated,
    required List<String> negated,
    required List<String> idioms,
  }) : _crisis = crisis,
       _elevated = elevated,
       _negated = negated,
       _idioms = idioms;

  /// Builds the rules from the decoded phrases.json map.
  factory SafetyRules.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) =>
        (json[key] as List).map((e) => e as String).toList();
    return SafetyRules(
      crisis: list('crisis'),
      elevated: list('elevated'),
      negated: list('negated'),
      idioms: list('idioms'),
    );
  }

  final List<String> _crisis;
  final List<String> _elevated;
  final List<String> _negated;
  final List<String> _idioms;

  static final _quotes = RegExp('[’‘`]');
  static final _punct = RegExp(r"[^\p{L}\p{M}\p{N}'\- ]+", unicode: true);
  static final _spaces = RegExp(r'\s+');

  /// Lowercase, unify apostrophes, drop punctuation (keeps Devanagari),
  /// collapse spaces, pad with one space on each side.
  static String normalise(String text) {
    final t =
        text
            .toLowerCase()
            .replaceAll(_quotes, "'")
            .replaceAll(_punct, ' ')
            .replaceAll(_spaces, ' ')
            .trim();
    return ' $t ';
  }

  /// Where [phrase] occurs in [haystack], as (start, end) positions.
  static List<(int, int)> _spans(String haystack, String phrase) {
    // Padded with spaces so "die" never matches inside "diet".
    final needle = ' ${normalise(phrase).trim()} ';
    final found = <(int, int)>[];
    var i = haystack.indexOf(needle);
    while (i >= 0) {
      found.add((i + 1, i + needle.length - 1));
      i = haystack.indexOf(needle, i + 1);
    }
    return found;
  }

  /// True if [phrase] occurs somewhere that no negated phrase covers.
  static bool _unexplained(
    String text,
    String phrase,
    List<(int, int)> negatedSpans,
  ) {
    for (final s in _spans(text, phrase)) {
      final covered = negatedSpans.any((n) => n.$1 <= s.$1 && s.$2 <= n.$2);
      if (!covered) return true;
    }
    return false;
  }

  RuleResult check(String text) {
    var t = normalise(text);
    for (final idiom in _idioms) {
      final n = ' ${normalise(idiom).trim()} ';
      while (t.contains(n)) {
        t = t.replaceFirst(n, ' ');
      }
    }
    final negatedSpans = <(int, int)>[];
    for (final p in _negated) {
      negatedSpans.addAll(_spans(t, p));
    }
    final negated = _negated.where((p) => _spans(t, p).isNotEmpty).toList();
    final elevated = _elevated.where((p) => _spans(t, p).isNotEmpty).toList();

    // A crisis phrase is explained only where it sits inside a negated
    // phrase ("I don't want to die"); a second, separate "want to die" in the
    // same message still counts.
    final unexplained =
        _crisis.where((c) => _unexplained(t, c, negatedSpans)).toList();

    if (unexplained.isNotEmpty) {
      return RuleResult(RiskLevel.crisis, unexplained);
    }
    if (negated.isNotEmpty || elevated.isNotEmpty) {
      return RuleResult(RiskLevel.elevated, [...negated, ...elevated]);
    }
    return const RuleResult(RiskLevel.none, []);
  }
}
