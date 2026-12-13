// The suggestion evals: labelled retrieval cases and scripted conversations
// (backend/evals). The scores are printed so they can be quoted, and CI
// fails if they drop below the bar.
import { describe, expect, test } from 'vitest';
import retrievalJson from '../evals/retrieval.json';
import conversationsJson from '../evals/conversations.json';
import { CATALOGUE, MIN_SCORE, retrieve } from '../src/companion/suggest';
import { makeApp, post, readEvents, scriptedModel, tier } from './helpers';

interface RetrievalCase {
  say: string;
  before?: string;
  expect: string | null;
  heldOut?: boolean;
}
interface ConversationCase {
  name: string;
  messages: [string, string][];
  model?: string[];
  shown?: string[];
  steady?: boolean;
  expect: { card: string | null; text?: string; crisis?: boolean };
}

const allRetrieval = (retrievalJson as { cases: RetrievalCase[] }).cases;
const retrievalCases = allRetrieval.filter((c) => !c.heldOut);
const heldOut = allRetrieval.filter((c) => c.heldOut);
const conversations = (conversationsJson as unknown as { cases: ConversationCase[] }).cases;

describe('retrieval evals', () => {
  const rows = retrievalCases.map((c) => {
    const turns = [
      ...(c.before ? [{ role: 'user' as const, text: c.before }] : []),
      { role: 'user' as const, text: c.say },
    ];
    const ranked = retrieve(turns, 3, MIN_SCORE).map((s) => s.item.id);
    return { c, ranked };
  });
  const labelled = rows.filter((r) => r.c.expect !== null);
  const none = rows.filter((r) => r.c.expect === null);
  const top1 = labelled.filter((r) => r.ranked[0] === r.c.expect).length;
  const top3 = labelled.filter((r) => r.ranked.includes(r.c.expect!)).length;
  const quiet = none.filter((r) => r.ranked.length === 0).length;

  test('scores', () => {
    const misses = labelled.filter((r) => r.ranked[0] !== r.c.expect).map((r) => `${r.c.say} -> ${r.ranked.join(',') || '-'} (want ${r.c.expect})`);
    console.log(
      `retrieval: top-1 ${top1}/${labelled.length}, top-3 ${top3}/${labelled.length}, nothing offered when nothing fits ${quiet}/${none.length}` +
        (misses.length ? `\n  misses:\n  ${misses.join('\n  ')}` : ''),
    );
    expect(top3 / labelled.length).toBeGreaterThanOrEqual(0.95);
    expect(top1 / labelled.length).toBeGreaterThanOrEqual(0.85);
    expect(quiet).toBe(none.length);
  });

  test('held-out phrasings (never tuned against)', () => {
    const rows = heldOut.map((c) => ({ c, ranked: retrieve([{ role: 'user', text: c.say }], 3, MIN_SCORE).map((s) => s.item.id) }));
    const hit1 = rows.filter((r) => r.ranked[0] === r.c.expect).length;
    const hit3 = rows.filter((r) => r.ranked.includes(r.c.expect!)).length;
    const wrong = rows.filter((r) => r.ranked.length > 0 && !r.ranked.includes(r.c.expect!)).length;
    console.log(`held-out: top-1 ${hit1}/${rows.length}, top-3 ${hit3}/${rows.length}, wrong card offered ${wrong}/${rows.length}, nothing offered ${rows.length - hit3 - wrong}/${rows.length}`);
    // A miss here means no card, which is safe; a wrong card is the failure that matters.
    expect(wrong / rows.length).toBeLessThanOrEqual(0.2);
  });

  test('every catalogue item is reachable by some case', () => {
    const reached = new Set(labelled.map((r) => r.c.expect));
    expect(CATALOGUE.filter((i) => !reached.has(i.id)).map((i) => i.id)).toEqual([]);
  });
});

describe('conversation evals', () => {
  for (const c of conversations) {
    test(c.name, async () => {
      const tiers = c.steady ? [] : [tier(scriptedModel(c.model ?? []))];
      const res = await makeApp({ tiers }).app.fetch(
        post('/v1/chat', {
          messages: c.messages.map(([role, text]) => ({ role, text })),
          ...(c.shown ? { context: { shown: c.shown } } : {}),
        }),
      );
      const events = await readEvents(res);
      const text = events.filter((e) => e.event === 'delta').map((e) => e.data.text).join('');
      const cards = events.filter((e) => e.event === 'suggest').map((e) => e.data.id);
      expect(text).not.toMatch(/<<|>>/);
      expect(cards.length).toBeLessThanOrEqual(1);
      expect(cards[0] ?? null).toBe(c.expect.card);
      if (c.expect.text !== undefined) expect(text.trim()).toBe(c.expect.text);
      if (c.expect.crisis) expect(events.find((e) => e.event === 'risk')?.data.level).toBe('crisis');
    });
  }
});
