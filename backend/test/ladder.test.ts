import { describe, expect, test } from 'vitest';
import { failingModel, makeApp, post, readEvents, scriptedModel, tier } from './helpers';
import { MemoryBreaker, cachedBreaker } from '../src/breaker';
import type { CompanionModel } from '../src/companion/gemini';

const chat = (text: string) => ({ messages: [{ role: 'user', text }] });
const modelOf = async (res: Response) => (await readEvents(res)).find((e) => e.event === 'model')?.data.name;

describe('reply ladder', () => {
  test('the first rung answers when it can', async () => {
    const gemini = scriptedModel(['hi'], 'gemini-x');
    const workers = scriptedModel(['hi'], 'llama');
    const { app } = makeApp({ tiers: [tier(gemini), tier(workers, 'workers')] });
    expect(await modelOf(await app.fetch(post('/v1/chat', chat('hello'))))).toBe('gemini-x');
    expect(workers.calls).toBe(0);
  });

  test('a rung that fails before its first word is skipped silently', async () => {
    const { app } = makeApp({ tiers: [tier(failingModel(500)), tier(scriptedModel(['hi'], 'llama'), 'workers')] });
    const events = await readEvents(await app.fetch(post('/v1/chat', chat('hello'))));
    expect(events.find((e) => e.event === 'model')?.data.name).toBe('llama');
    expect(events.some((e) => e.event === 'error')).toBe(false);
  });

  test('every rung down: steady mode answers', async () => {
    const { app } = makeApp({ tiers: [tier(failingModel()), tier(failingModel(), 'workers')] });
    expect(await modelOf(await app.fetch(post('/v1/chat', chat('I cannot sleep at night'))))).toBe('steady');
  });

  test('a spent per-user budget moves that person to the next rung', async () => {
    const gemini = scriptedModel(['g'], 'gemini-x');
    const { app } = makeApp({ tiers: [tier(gemini, 'gemini', 1), tier(scriptedModel(['w'], 'llama'), 'workers')] });
    expect(await modelOf(await app.fetch(post('/v1/chat', chat('one'))))).toBe('gemini-x');
    expect(await modelOf(await app.fetch(post('/v1/chat', chat('two'))))).toBe('llama');
    // Someone else still has their own budget.
    expect(await modelOf(await app.fetch(post('/v1/chat', chat('three'), 'good-bob')))).toBe('gemini-x');
  });

  test('a project-wide quota error opens the breaker, so later messages skip that rung', async () => {
    const down = failingModel(429);
    const breaker = new MemoryBreaker();
    const { app } = makeApp({ breaker, tiers: [tier(down), tier(scriptedModel(['w'], 'llama'), 'workers')] });
    await app.fetch(post('/v1/chat', chat('one')));
    await app.fetch(post('/v1/chat', chat('two'), 'good-bob'));
    expect(down.calls).toBe(1);
    expect(await breaker.isOpen('gemini')).toBe(true);
  });

  test('an ordinary failure does not open the breaker', async () => {
    const breaker = new MemoryBreaker();
    const { app } = makeApp({ breaker, tiers: [tier(failingModel(500))] });
    await app.fetch(post('/v1/chat', chat('one')));
    expect(await breaker.isOpen('gemini')).toBe(false);
  });

  test('a reply that breaks off mid-sentence is replaced by a whole one', async () => {
    const flaky: CompanionModel = {
      async *stream() {
        yield { model: 'gemini-x', delta: 'I hear that' };
        throw new Error('connection reset');
      },
    };
    const events = await readEvents(await makeApp({ tiers: [tier(flaky)] }).app.fetch(post('/v1/chat', chat('bad day'))));
    const retract = events.find((e) => e.event === 'retract');
    expect(retract?.data.text.length).toBeGreaterThan(10);
    expect(events.some((e) => e.event === 'error')).toBe(false);
    expect(events.at(-1)?.event).toBe('done');
  });
});

describe('breaker', () => {
  test('closes again after its time', async () => {
    let t = 0;
    const b = new MemoryBreaker(() => t);
    await b.trip('gemini', 1000);
    expect(await b.isOpen('gemini')).toBe(true);
    t = 1001;
    expect(await b.isOpen('gemini')).toBe(false);
  });

  test('the cached breaker asks the store at most once per cache window', async () => {
    let reads = 0;
    let t = 0;
    const store = { get: async () => { reads++; return 0; }, set: async () => undefined };
    const b = cachedBreaker(store, 30_000, () => t);
    await b.isOpen('gemini');
    await b.isOpen('gemini');
    expect(reads).toBe(1);
    t = 31_000;
    await b.isOpen('gemini');
    expect(reads).toBe(2);
  });

  test('a store that is down never blocks a reply', async () => {
    const store = { get: async () => { throw new Error('down'); }, set: async () => { throw new Error('down'); } };
    const b = cachedBreaker(store);
    expect(await b.isOpen('gemini')).toBe(false);
    await b.trip('gemini', 1000);
    expect(await b.isOpen('gemini')).toBe(true);
  });
});
