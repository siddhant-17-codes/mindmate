// Grounded suggestions: after listening, Irene may offer one small step, but
// only one that exists in the app (shared/irene/suggestions.json).
//
// 1. Retrieve: score the catalogue against what the person said (latest
//    message first, the one before at half weight). The top few become
//    the only choices the model is shown.
// 2. Ask: the model may end its reply with <<step:id>> when one genuinely
//    helps. The marker never reaches the person; it is cut from the stream.
// 3. Check: the id must be one of the choices it was given, and the rules
//    below must hold. Otherwise no card is shown.
import catalogueJson from '../../../shared/irene/suggestions.json';
import { normalise } from '../safety/rules';
import type { ChatTurn } from './gemini';
import type { DayPartId } from './daypart';

export interface Suggestion {
  id: string;
  kind: 'moment' | 'practice';
  title: string;
  minutes: number;
  about: string;
  keywords: string[];
  /** Parts of the day this fits best; a small boost when the phrase already matches. */
  when?: DayPartId[];
  /** Parts of the day it is never offered in. */
  never?: DayPartId[];
}

export const CATALOGUE: Suggestion[] = (catalogueJson as { items: Suggestion[] }).items;
const BY_ID = new Map(CATALOGUE.map((s) => [s.id, s]));

export const MIN_SCORE = 1;
/** Steady mode has no model to judge whether a step fits, so it needs a clearer match. */
export const STEADY_MIN_SCORE = 2;
export const TOP_K = 3;

export interface Scored {
  item: Suggestion;
  score: number;
}

function weightOf(phrase: string): number {
  // A phrase ("can't sleep") says more than a single word ("low").
  return phrase.trim().split(/\s+/).length > 1 ? 2 : 1;
}

function scoreText(text: string, item: Suggestion): number {
  const hay = normalise(text);
  let score = 0;
  for (const k of item.keywords) {
    const needle = ` ${normalise(k).trim()} `;
    if (needle.trim() && hay.includes(needle)) score += weightOf(k);
  }
  return score;
}

/** The catalogue ranked for this conversation, best first, above [min]. */
export function retrieve(turns: ChatTurn[], k = TOP_K, min = MIN_SCORE, part?: DayPartId): Scored[] {
  const said = turns.filter((t) => t.role === 'user').map((t) => t.text);
  const latest = said[said.length - 1] ?? '';
  const before = said[said.length - 2] ?? '';
  return CATALOGUE.filter((item) => !(part && item.never?.includes(part)))
    .map((item) => {
      const said = scoreText(latest, item) + 0.5 * scoreText(before, item);
      // The time of day only helps something the person already described.
      const fits = part && said > 0 && item.when?.includes(part) ? 1 : 0;
      return { item, score: said + fits };
    })
    .filter((s) => s.score >= min)
    .sort((a, b) => b.score - a.score || CATALOGUE.indexOf(a.item) - CATALOGUE.indexOf(b.item))
    .slice(0, k);
}

export interface SuggestRules {
  level: string;
  turns: ChatTurn[];
  /** Ids already shown in this conversation. */
  shown: string[];
  /** Part of the day on the person's phone, when known. */
  part?: DayPartId;
}

/** Whether a card may be offered at all on this reply. */
export function mayOffer(r: SuggestRules): boolean {
  if (r.level === 'crisis') return false;
  // Never in the first reply: listen first.
  if (!r.turns.some((t) => t.role === 'assistant')) return false;
  return true;
}

/** The choices for this reply, after the rules; empty means no card. */
export function choicesFor(r: SuggestRules, min = MIN_SCORE): Suggestion[] {
  if (!mayOffer(r)) return [];
  const shown = new Set(r.shown);
  return retrieve(r.turns, TOP_K + shown.size, min, r.part)
    .map((s) => s.item)
    .filter((i) => !shown.has(i.id))
    .slice(0, TOP_K);
}

/** What the model is told about the choices it has. */
export function suggestBlock(choices: Suggestion[]): string {
  if (choices.length === 0) return '';
  const list = choices.map((c) => `- ${c.id}: ${c.title} (${c.minutes} min). ${c.about}`).join('\n');
  return (
    '\n\nThe app has these short exercises that may fit what the user said:\n' +
    list +
    '\nOnly if one would genuinely help right now, and the user seems open to doing something rather than only being heard, ' +
    'mention it in one natural sentence and end your reply with a last line exactly like <<step:ID>> using one ID from this list. ' +
    'Otherwise, add nothing. Never invent an ID, never offer more than one, and never use the marker if the user is in distress or just wants to talk.'
  );
}

/** Whether [id] is a real suggestion the model was offered. */
export function validChoice(id: string | null, choices: Suggestion[]): Suggestion | null {
  if (!id) return null;
  const found = choices.find((c) => c.id === id);
  return found ?? null;
}

export function byId(id: string): Suggestion | undefined {
  return BY_ID.get(id);
}

const MARKER = /<<\s*step\s*:\s*([a-z_]+)\s*>>/i;
const START = '<<';

/**
 * Cuts <<step:id>> out of a streamed reply. Text that could be the start of
 * a marker is held back until it is clear; everything else goes straight
 * through, so the person still sees words as they come.
 */
export class MarkerFilter {
  private held = '';
  id: string | null = null;

  /** Text safe to show now. */
  push(delta: string): string {
    this.held += delta;
    let out = '';
    for (;;) {
      const m = this.held.match(MARKER);
      if (m && m.index !== undefined) {
        this.id ??= m[1].toLowerCase();
        out += this.held.slice(0, m.index);
        this.held = this.held.slice(m.index + m[0].length);
        continue;
      }
      break;
    }
    const open = this.held.indexOf(START);
    if (open >= 0) {
      // Give up holding if it is clearly not a marker.
      if (this.held.length - open > 40) {
        out += this.held;
        this.held = '';
      } else {
        out += this.held.slice(0, open);
        this.held = this.held.slice(open);
      }
    } else if (this.held.endsWith('<')) {
      out += this.held.slice(0, -1);
      this.held = '<';
    } else {
      out += this.held;
      this.held = '';
    }
    return out;
  }

  /** Whatever was held back, once the stream has ended. */
  end(): string {
    const rest = this.held.replace(MARKER, '');
    this.held = '';
    return rest;
  }
}

/** A reply with any marker removed and trailing space tidied. */
export function stripMarker(text: string): { text: string; id: string | null } {
  const f = new MarkerFilter();
  const out = (f.push(text) + f.end()).replace(/[ \t]+$/gm, '').trimEnd();
  return { text: out, id: f.id };
}
