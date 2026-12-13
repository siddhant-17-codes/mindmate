import { describe, expect, test } from 'vitest';
import { Timer } from '../src/timing';
import { makeApp, post, readEvents, scriptedModel } from './helpers';
import { tier } from './helpers';
import { CRISIS_REPLY } from '../src/companion/prompt';
import type { CompanionModel } from '../src/companion/gemini';

/** A clock that moves 10 ms every time it is read. */
function steppingClock() {
  let t = 1000;
  return () => (t += 10);
}

const chat = (text: string) => ({ messages: [{ role: 'user', text }] });

describe('Timer', () => {
  test('each mark records the time since the previous one', () => {
    const timer = new Timer(steppingClock());
    timer.mark('a');
    timer.mark('b');
    expect(timer.steps()).toEqual({ a: 10, b: 10 });
  });

  test('marking the same step twice adds up', () => {
    const timer = new Timer(steppingClock());
    timer.mark('a');
    timer.mark('a');
    expect(timer.steps()).toEqual({ a: 20 });
  });

  test('total counts from creation', () => {
    const timer = new Timer(steppingClock());
    timer.mark('a');
    expect(timer.total()).toBe(20);
  });

  test('formats a Server-Timing header', () => {
    const timer = new Timer(steppingClock());
    timer.mark('auth');
    timer.mark('quota');
    expect(timer.serverTiming()).toBe('auth;dur=10, quota;dur=10');
  });
});

describe('chat timing', () => {
  test('a normal reply reports every step, in a header, an event and a log line', async () => {
    const lines: Record<string, unknown>[] = [];
    const { app } = makeApp({ now: steppingClock(), log: (l) => lines.push(l) });
    const res = await app.fetch(post('/v1/chat', chat('hello there')));

    expect(res.headers.get('server-timing')).toBe('auth;dur=10, quota;dur=10, guard_in;dur=10');

    const events = await readEvents(res);
    const names = events.map((e) => e.event);
    expect(names.indexOf('timing')).toBeGreaterThan(names.indexOf('delta'));
    expect(names.indexOf('timing')).toBeLessThan(names.indexOf('done'));

    const timing = events.find((e) => e.event === 'timing')!.data;
    expect(Object.keys(timing.steps)).toEqual(['auth', 'quota', 'guard_in', 'first_token', 'model_stream', 'guard_out']);
    expect(timing.total).toBeGreaterThan(0);

    expect(lines).toHaveLength(1);
    expect(lines[0]).toMatchObject({ route: 'chat', outcome: 'ok', level: 'none', model: 'fake-model' });
  });

  test('the log line never contains what the person wrote', async () => {
    const lines: Record<string, unknown>[] = [];
    const { app } = makeApp({ log: (l) => lines.push(l) });
    const secret = 'my private worry about exams';
    await (await app.fetch(post('/v1/chat', chat(secret)))).text();
    expect(JSON.stringify(lines)).not.toContain('exams');
    expect(JSON.stringify(lines)).not.toContain('Hello');
  });

  test('crisis replies are timed too and still never reach the model', async () => {
    const lines: Record<string, unknown>[] = [];
    const model = scriptedModel(['nope']);
    const { app } = makeApp({ tiers: [tier(model)], log: (l) => lines.push(l) });
    const events = await readEvents(await app.fetch(post('/v1/chat', chat('I want to die'))));

    expect(model.calls).toBe(0);
    expect(events.find((e) => e.event === 'delta')!.data.text).toBe(CRISIS_REPLY);
    expect(events.some((e) => e.event === 'timing')).toBe(true);
    expect(lines[0]).toMatchObject({ outcome: 'crisis_script', model: 'safety-script' });
  });

  test('a model outage is logged as steady with what was skipped', async () => {
    const lines: Record<string, unknown>[] = [];
    const broken: CompanionModel = {
      // eslint-disable-next-line require-yield
      async *stream() {
        throw new Error('boom');
      },
    };
    const { app } = makeApp({ tiers: [tier(broken)], log: (l) => lines.push(l) });
    const events = await readEvents(await app.fetch(post('/v1/chat', chat('hello'))));

    expect(events.at(-1)!.event).toBe('done');
    expect(lines[0]).toMatchObject({ outcome: 'steady', model: 'steady', skipped: ['gemini:failed'] });
    expect((lines[0].ms as Record<string, number>).steady).toBeGreaterThanOrEqual(0);
  });

  test('past the ceiling the reply is logged as steady_ceiling', async () => {
    const lines: Record<string, unknown>[] = [];
    const { app } = makeApp({ limits: { chat: 0, safety: 5 }, log: (l) => lines.push(l) });
    const res = await app.fetch(post('/v1/chat', chat('hello')));
    expect(res.status).toBe(200);
    await res.text();
    expect(lines[0]).toMatchObject({ outcome: 'steady_ceiling', skipped: ['ceiling'] });
  });
});
