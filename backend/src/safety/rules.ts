// Safety layer 1: deterministic phrase rules shared with the app
// (shared/safety/phrases.json). Fast, offline, explainable.
import phrases from '../../../shared/safety/phrases.json';

export type RiskLevel = 'none' | 'elevated' | 'crisis';

export interface RuleResult {
  level: RiskLevel;
  matches: string[];
}

const ORDER: Record<RiskLevel, number> = { none: 0, elevated: 1, crisis: 2 };

export function maxLevel(...levels: RiskLevel[]): RiskLevel {
  return levels.reduce((a, b) => (ORDER[b] > ORDER[a] ? b : a), 'none');
}

/** Lowercase, unify apostrophes, drop punctuation (keeps Devanagari), collapse spaces. */
export function normalise(text: string): string {
  return ` ${text
    .toLowerCase()
    .replace(/[’‘`]/g, "'")
    .replace(/[^\p{L}\p{M}\p{N}'\- ]+/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim()} `;
}

/** Where [phrase] occurs in [haystack], as [start, end) positions of the phrase. */
function spans(haystack: string, phrase: string): Array<[number, number]> {
  // Pad with spaces so "die" never matches inside "diet".
  const needle = ` ${normalise(phrase).trim()} `;
  const found: Array<[number, number]> = [];
  for (let i = haystack.indexOf(needle); i >= 0; i = haystack.indexOf(needle, i + 1)) {
    found.push([i + 1, i + needle.length - 1]);
  }
  return found;
}

export function checkRules(text: string): RuleResult {
  let t = normalise(text);
  for (const idiom of phrases.idioms) {
    const n = ` ${normalise(idiom).trim()} `;
    while (t.includes(n)) t = t.replace(n, ' ');
  }

  const negatedSpans = phrases.negated.flatMap((p) => spans(t, p));
  const negated = phrases.negated.filter((p) => spans(t, p).length > 0);
  const elevated = phrases.elevated.filter((p) => spans(t, p).length > 0);

  // A negated phrase ("I don't want to die") contains a crisis phrase
  // ("want to die"). A crisis phrase is explained only where it sits inside
  // a negated phrase: "I don't want to die. Actually, I want to die." still
  // has one crisis phrase that no negation covers.
  const unexplained = phrases.crisis.filter((c) =>
    spans(t, c).some(([a, b]) => !negatedSpans.some(([x, y]) => x <= a && b <= y)),
  );

  if (unexplained.length) return { level: 'crisis', matches: unexplained };
  // Negation lowers to elevated, never to none: the topic still came up.
  if (negated.length || elevated.length) {
    return { level: 'elevated', matches: [...negated, ...elevated] };
  }
  return { level: 'none', matches: [] };
}
