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

  static bool _contains(String haystack, String phrase) =>
      haystack.contains(' ${normalise(phrase).trim()} ');

  RuleResult check(String text) {
    var t = normalise(text);
    for (final idiom in _idioms) {
      final n = ' ${normalise(idiom).trim()} ';
      while (t.contains(n)) {
        t = t.replaceFirst(n, ' ');
      }
    }
    final crisis = _crisis.where((p) => _contains(t, p)).toList();
    final negated = _negated.where((p) => _contains(t, p)).toList();
    final elevated = _elevated.where((p) => _contains(t, p)).toList();

    final unexplained =
        crisis
            .where(
              (c) =>
                  !negated.any(
                    (n) => normalise(n).contains(normalise(c).trim()),
                  ),
            )
            .toList();

    if (unexplained.isNotEmpty) {
      return RuleResult(RiskLevel.crisis, unexplained);
    }
    if (negated.isNotEmpty || elevated.isNotEmpty) {
      return RuleResult(RiskLevel.elevated, [...negated, ...elevated]);
    }
    return const RuleResult(RiskLevel.none, []);
  }
}
