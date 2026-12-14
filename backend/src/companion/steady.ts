// Steady mode: Irene's replies when no language model is available.
// Deterministic and written ahead of time (shared/irene/responses.json), so a
// person always gets an answer. The phone runs the same algorithm in Dart
// (packages/mindmate_core/lib/src/irene_steady.dart); shared/irene/cases.json
// keeps the two in step.
import bankJson from '../../../shared/irene/responses.json';
import { normalise } from '../safety/rules';
import type { ChatTurn } from './gemini';

export type Lang = 'en' | 'hi' | 'hinglish';

export interface Situation {
  id: string;
  group: string;
  keys: string[];
  /** Only matches messages up to this many words (greetings, "ok", "thanks"). */
  maxWords?: number;
  /** Boundary situations: stay quiet when the message sounds like someone describing what was done to them. */
  unless?: string[];
  replies: Record<Lang, string[]>;
}

export interface Bank {
  version: number;
  hinglishMarkers: string[];
  openQuestion: Record<Lang, string[]>;
  situations: Situation[];
}

export interface SteadyReply {
  text: string;
  /** Matched situation id, or null when the open question was used. */
  situation: string | null;
  lang: Lang;
}

export const BANK = bankJson as Bank;

/** The group of situations about conduct (sexual messages, insults, role changes). Answered without a model. */
export const BOUNDARY = 'boundary';

/** Score needed for a situation to answer; below it the open question is used. */
export const MIN_SCORE = 1;
/** Weight of the person's two previous messages, so "yes" or "idk" keeps the thread. */
export const HISTORY_WEIGHT = 0.4;

export function detectLang(text: string, bank: Bank = BANK): Lang {
  if (/[ऀ-ॿ]/.test(text)) return 'hi';
  const t = normalise(text);
  const hits = bank.hinglishMarkers.filter((m) => t.includes(` ${m} `)).length;
  return hits >= 1 ? 'hinglish' : 'en';
}

function keyScore(t: string, key: string): number {
  const k = normalise(key).trim();
  if (!k || !t.includes(` ${k} `)) return 0;
  return 1 + 0.5 * (k.split(' ').length - 1);
}

export function wordCount(text: string): number {
  const t = normalise(text).trim();
  return t ? t.split(' ').length : 0;
}

export function scoreSituation(s: Situation, current: string, previous: string[]): number {
  if (s.maxWords !== undefined && wordCount(current) > s.maxWords) return 0;
  const now = normalise(current);
  if (s.unless?.some((u) => now.includes(` ${normalise(u).trim()} `))) return 0;
  const before = previous.map(normalise);
  let score = 0;
  for (const key of s.keys) {
    score += keyScore(now, key);
    for (const p of before) score += HISTORY_WEIGHT * keyScore(p, key);
  }
  return score;
}

/**
 * Best situation for the last user message, or null when nothing fits well.
 * The latest message leads: earlier messages only count when the latest one
 * matches nothing on its own ("yes it happened again"), and then at a lower weight.
 */
export function match(turns: ChatTurn[], bank: Bank = BANK): Situation | null {
  const users = turns.filter((t) => t.role === 'user').map((t) => t.text);
  const current = users[users.length - 1] ?? '';
  const previous = users.slice(-3, -1);
  return (
    best(bank, (s) => scoreSituation(s, current, [])) ??
    // Earlier messages never carry a boundary forward: "sorry" is not a second offence.
    best(bank, (s) => (s.group === BOUNDARY ? 0 : scoreSituation(s, current, previous)))
  );
}

function best(bank: Bank, score: (s: Situation) => number): Situation | null {
  let top: Situation | null = null;
  let topScore = 0;
  for (const s of bank.situations) {
    const v = score(s);
    if (v > topScore) {
      top = s;
      topScore = v;
    }
  }
  return topScore >= MIN_SCORE ? top : null;
}

/** Small stable hash (FNV-1a) so the same message picks the same variant on server and phone. */
export function stableHash(text: string): number {
  let h = 0x811c9dc5;
  for (const ch of text) {
    h ^= ch.codePointAt(0)!;
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h >>> 0;
}

/** Picks a variant not yet said in this conversation, when there is one. */
export function pick(options: string[], turns: ChatTurn[], seed: string, ordered = false): string {
  const said = new Set(turns.filter((t) => t.role === 'assistant').map((t) => t.text.trim()));
  const fresh = options.filter((o) => !said.has(o.trim()));
  // Boundaries go in order, firmer each time, and end on the last one.
  if (ordered) return fresh.length ? fresh[0] : options[options.length - 1];
  const pool = fresh.length ? fresh : options;
  return pool[stableHash(seed) % pool.length];
}

export function steadyReply(turns: ChatTurn[], bank: Bank = BANK): SteadyReply {
  const last = [...turns].reverse().find((t) => t.role === 'user')?.text ?? '';
  const lang = detectLang(last, bank);
  const situation = match(turns, bank);
  const options = situation ? situation.replies[lang] ?? situation.replies.en : bank.openQuestion[lang];
  return { text: pick(options, turns, last, situation?.group === BOUNDARY), situation: situation?.id ?? null, lang };
}

/**
 * The boundary this message crosses, from the latest message alone, or null.
 * Used before any model runs: these are answered with fixed, reviewed words.
 */
export function boundaryFor(turns: ChatTurn[], bank: Bank = BANK): Situation | null {
  const last = [...turns].reverse().find((t) => t.role === 'user')?.text ?? '';
  const top = best(bank, (s) => (s.group === BOUNDARY ? scoreSituation(s, last, []) : 0));
  return top;
}
