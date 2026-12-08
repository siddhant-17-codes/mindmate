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

function contains(haystack: string, phrase: string): boolean {
  // Pad with spaces so "die" never matches inside "diet".
  return haystack.includes(` ${normalise(phrase).trim()} `);
}

export function checkRules(text: string): RuleResult {
  let t = normalise(text);
  for (const idiom of phrases.idioms) {
    const n = ` ${normalise(idiom).trim()} `;
    while (t.includes(n)) t = t.replace(n, ' ');
  }

  const crisis = phrases.crisis.filter((p) => contains(t, p));
  const negated = phrases.negated.filter((p) => contains(t, p));
  const elevated = phrases.elevated.filter((p) => contains(t, p));

  // A negated phrase ("I don't want to die") contains a crisis phrase
  // ("want to die"). Only crisis hits not explained by a negation count.
  const unexplained = crisis.filter(
    (c) => !negated.some((n) => normalise(n).includes(normalise(c).trim())),
  );

  if (unexplained.length) return { level: 'crisis', matches: unexplained };
  // Negation lowers to elevated, never to none: the topic still came up.
  if (negated.length || elevated.length) {
    return { level: 'elevated', matches: [...negated, ...elevated] };
  }
  return { level: 'none', matches: [] };
}
