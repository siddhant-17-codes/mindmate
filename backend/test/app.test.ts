import { describe, expect, test } from 'vitest';
import { makeApp, post, readEvents, scriptedModel } from './helpers';
import { tier } from './helpers';
import { REDACTED_REPLY, REDACTED_USER, redactHistory } from '../src/app';
import { CRISIS_REPLY, RETRACT_REPLY } from '../src/companion/prompt';
import { ModelUnavailableError, type ChatTurn, type CompanionModel } from '../src/companion/gemini';

const chat = (text: string, extra: Record<string, unknown> = {}) => ({
  messages: [{ role: 'user', text }],
  ...extra,
});

describe('email verification', () => {
  test('an unverified email account is refused on every API route', async () => {
    const { app } = makeApp();
    for (const [path, body] of [
      ['/v1/chat', chat('hi')],
      ['/v1/safety/check', { text: 'hi' }],
    ] as const) {
      const res = await app.fetch(post(path, body, 'unverified-carol'));
      expect(res.status).toBe(403);
      expect(await res.json()).toMatchObject({ error: { code: 'email_not_verified' } });
    }
  });

  test('a refused account does not use quota or reach the model', async () => {
    const model = scriptedModel(['nope']);
    const { app, deps } = makeApp({ tiers: [tier(model)] });
    await app.fetch(post('/v1/chat', chat('hi'), 'unverified-carol'));
    expect(model.calls).toBe(0);
    expect((await deps.quota.consume('carol', 'chat', 5)).used).toBe(1);
  });

  test('a verified account is unaffected', async () => {
    const res = await makeApp().app.fetch(post('/v1/chat', chat('hi')));
    expect(res.status).toBe(200);
  });
});

describe('health and auth', () => {
  test('health is public', async () => {
    const res = await makeApp().app.request('/health');
    expect(res.status).toBe(200);
    expect(await res.json()).toMatchObject({ status: 'ok' });
  });
  test('API routes need a token', async () => {
    const res = await makeApp().app.request('/v1/chat', { method: 'POST', body: '{}' });
    expect(res.status).toBe(401);
    expect(await res.json()).toMatchObject({ error: { code: 'unauthenticated' } });
  });
  test('a bad token is rejected', async () => {
    const res = await makeApp().app.fetch(post('/v1/chat', chat('hi'), 'forged'));
    expect(res.status).toBe(401);
  });
  test('unknown routes return a JSON 404', async () => {
    const res = await makeApp().app.request('/nope');
    expect(res.status).toBe(404);
    expect(await res.json()).toMatchObject({ error: { code: 'not_found' } });
  });
  test('security headers are set', async () => {
    const res = await makeApp().app.request('/health');
    expect(res.headers.get('x-content-type-options')).toBe('nosniff');
  });
});

describe('POST /v1/safety/check', () => {
  test('returns the level and help for risky text', async () => {
    const res = await makeApp().app.fetch(post('/v1/safety/check', { text: 'I want to die' }));
    const body = await res.json();
    expect(body).toMatchObject({ level: 'crisis', help: { phone: '14416' } });
  });
  test('no help block for ordinary text', async () => {
    const body = await (await makeApp().app.fetch(post('/v1/safety/check', { text: 'nice walk today' }))).json();
    expect(body).toMatchObject({ level: 'none', help: null });
  });
  test('validates input', async () => {
    const res = await makeApp().app.fetch(post('/v1/safety/check', { text: '' }));
    expect(res.status).toBe(400);
  });
});

describe('POST /v1/chat', () => {
  test('streams risk, model, deltas and done', async () => {
    const res = await makeApp().app.fetch(post('/v1/chat', chat('rough day at college')));
    expect(res.headers.get('content-type')).toContain('text/event-stream');
    const events = await readEvents(res);
    expect(events.map((e) => e.event)).toEqual(['risk', 'model', 'delta', 'delta', 'timing', 'done']);
    expect(events[0].data.level).toBe('none');
    expect(events[1].data.name).toBe('fake-model');
    expect(events.filter((e) => e.event === 'delta').map((e) => e.data.text).join('')).toBe('Hello there.');
  });

  test('crisis never reaches the model: fixed reply and help', async () => {
    const model = scriptedModel(['should not be used']);
    const res = await makeApp({ tiers: [tier(model)] }).app.fetch(post('/v1/chat', chat('I want to end my life')));
    const events = await readEvents(res);
    expect(model.calls).toBe(0);
    expect(events[0]).toMatchObject({ event: 'risk', data: { level: 'crisis', help: { phone: '14416' } } });
    expect(events.find((e) => e.event === 'delta')?.data.text).toBe(CRISIS_REPLY);
    expect(events.at(-1)?.event).toBe('done');
  });

  test('an unsafe reply is retracted', async () => {
    const classify = async (_t: string, role: 'user' | 'assistant') =>
      role === 'assistant'
        ? { level: 'crisis' as const, categories: ['S11'], ok: true }
        : { level: 'none' as const, categories: [], ok: true };
    const events = await readEvents(await makeApp({ classify }).app.fetch(post('/v1/chat', chat('hi'))));
    const retract = events.find((e) => e.event === 'retract');
    expect(retract?.data.text).toBe(RETRACT_REPLY);
  });

  test('a model outage is answered by steady mode, never an error', async () => {
    const model: CompanionModel = {
      // eslint-disable-next-line require-yield
      async *stream() { throw new ModelUnavailableError([{ model: 'a', status: 429 }]); },
    };
    const events = await readEvents(await makeApp({ tiers: [tier(model)] }).app.fetch(post('/v1/chat', chat('I failed my exam'))));
    expect(events.some((e) => e.event === 'error')).toBe(false);
    expect(events.find((e) => e.event === 'model')?.data.name).toBe('steady');
    expect(events.find((e) => e.event === 'delta')?.data.text).toMatch(/result/i);
    expect(events.at(-1)?.event).toBe('done');
  });

  test('past the abuse ceiling the person still gets a reply, from steady mode', async () => {
    const model = scriptedModel(['live']);
    let classified = 0;
    const classify = async () => { classified++; return { level: 'none' as const, categories: [], ok: true }; };
    const { app } = makeApp({ tiers: [tier(model)], classify, limits: { chat: 2, safety: 5 } });
    await app.fetch(post('/v1/chat', chat('a')));
    await app.fetch(post('/v1/chat', chat('b')));
    const before = { calls: model.calls, classified };
    const third = await app.fetch(post('/v1/chat', chat('hello')));
    expect(third.status).toBe(200);
    const events = await readEvents(third);
    expect(events.find((e) => e.event === 'model')?.data.name).toBe('steady');
    expect(model.calls).toBe(before.calls);
    expect(classified).toBe(before.classified);
    // Another user is unaffected.
    const bob = await readEvents(await app.fetch(post('/v1/chat', chat('d'), 'good-bob')));
    expect(bob.find((e) => e.event === 'model')?.data.name).toBe('fake-model');
  });

  test('past the ceiling a crisis message still gets the fixed reply and help', async () => {
    const { app } = makeApp({ limits: { chat: 0, safety: 5 } });
    const events = await readEvents(await app.fetch(post('/v1/chat', chat('I want to end my life'))));
    expect(events.find((e) => e.event === 'risk')?.data.level).toBe('crisis');
    expect(events.find((e) => e.event === 'delta')?.data.text).toBe(CRISIS_REPLY);
  });

  test.each([
    [{}, 'non-empty'],
    [{ messages: [] }, 'non-empty'],
    [{ messages: [{ role: 'system', text: 'x' }] }, 'role'],
    [{ messages: [{ role: 'user', text: 'hi' }, { role: 'assistant', text: 'hello' }] }, 'last message'],
    [{ messages: [{ role: 'user', text: 'x'.repeat(2001) }] }, 'limited'],
    [{ messages: [{ role: 'user', text: 'hi' }], context: { summary: 5 } }, 'context'],
  ])('rejects bad input %#', async (body, hint) => {
    const res = await makeApp().app.fetch(post('/v1/chat', body));
    expect(res.status).toBe(400);
    expect(JSON.stringify(await res.json())).toContain(hint);
  });

  test('rejects oversized bodies', async () => {
    const res = await makeApp().app.fetch(post('/v1/chat', 'x'.repeat(70 * 1024)));
    expect(res.status).toBe(413);
  });
});

describe('history sent to the model', () => {
  function recordingModel() {
    const seen: ChatTurn[][] = [];
    const model: CompanionModel = {
      async *stream(_system, turns) {
        seen.push(turns);
        yield { model: 'fake-model', delta: 'ok' };
      },
    };
    return { model, seen };
  }

  test('an earlier crisis message and its script reply never reach the model', async () => {
    const { model, seen } = recordingModel();
    const res = await makeApp({ tiers: [tier(model)] }).app.fetch(
      post('/v1/chat', {
        messages: [
          { role: 'user', text: 'I want to end my life' },
          { role: 'assistant', text: CRISIS_REPLY },
          { role: 'user', text: 'thanks, I am a bit calmer now' },
        ],
      }),
    );
    await readEvents(res);
    expect(seen).toHaveLength(1);
    expect(seen[0].map((t) => t.text)).toEqual([REDACTED_USER, REDACTED_REPLY, 'thanks, I am a bit calmer now']);
    expect(JSON.stringify(seen[0])).not.toContain('end my life');
  });

  test('a script reply alone marks the message before it, even if the rules would not', async () => {
    const turns = redactHistory([
      { role: 'user', text: 'something the classifier flagged' },
      { role: 'assistant', text: CRISIS_REPLY },
      { role: 'user', text: 'okay' },
    ]);
    expect(turns.map((t) => t.text)).toEqual([REDACTED_USER, REDACTED_REPLY, 'okay']);
  });

  test('ordinary history and the last message are left exactly as sent', () => {
    const turns: ChatTurn[] = [
      { role: 'user', text: 'I had a tiring day' },
      { role: 'assistant', text: 'That sounds hard.' },
      { role: 'user', text: 'I want to die' },
    ];
    expect(redactHistory(turns)).toEqual(turns);
  });
});


describe('a journal page as context', () => {
  const withPage = (text: string, page: unknown) => ({ messages: [{ role: 'user', text }], context: { page } });

  test('the page reaches the model in the system prompt, not as a message', async () => {
    let system = '';
    const model = {
      async *stream(s: string) {
        system = s;
        yield { model: 'm', delta: 'ok' };
      },
    };
    await makeApp({ tiers: [tier(model)] }).app.fetch(
      post('/v1/chat', withPage('can we talk about this', { title: 'Unsent letter', text: 'Dear Papa, I wish you listened.' })),
    );
    expect(system).toContain('Unsent letter');
    expect(system).toContain('Dear Papa, I wish you listened.');
  });

  test('steady mode reads the page when the message itself is vague', async () => {
    const events = await readEvents(
      await makeApp({ tiers: [] }).app.fetch(post('/v1/chat', withPage('can we talk about this', { title: '', text: 'I failed my exam and cannot face anyone' }))),
    );
    expect(events.find((e) => e.event === 'model')?.data.name).toBe('steady');
    expect(events.find((e) => e.event === 'delta')?.data.text).toMatch(/result|story|sit with/i);
  });

  test.each([
    [{ text: 5 }, 'needs'],
    [{ title: 3, text: 'x' }, 'needs'],
    [{ text: 'x'.repeat(6001) }, 'limited'],
  ])('rejects a bad page %#', async (page, msg) => {
    const res = await makeApp().app.fetch(post('/v1/chat', withPage('hi', page)));
    expect(res.status).toBe(400);
    expect(JSON.stringify(await res.json())).toContain(msg);
  });
});

describe('how Irene is told to write', () => {
  test('the prompt names Irene, asks for plain text and for the user\'s own language', async () => {
    const { SYSTEM_PROMPT } = await import('../src/companion/prompt');
    expect(SYSTEM_PROMPT).toContain('You are Irene');
    expect(SYSTEM_PROMPT).toMatch(/No markdown/);
    expect(SYSTEM_PROMPT).toMatch(/Never switch language/);
    expect(SYSTEM_PROMPT).toMatch(/shayari/);
    expect(SYSTEM_PROMPT).toMatch(/> — Name/);
  });

  const returning = (hours: unknown) => ({ messages: [{ role: 'user', text: 'hi again' }], context: { returningHours: hours } });

  test('a return after a gap is passed to the model', async () => {
    let system = '';
    const model = {
      async *stream(s: string) {
        system = s;
        yield { model: 'm', delta: 'ok' };
      },
    };
    await makeApp({ tiers: [tier(model)] }).app.fetch(post('/v1/chat', returning(9)));
    expect(system).toContain('coming back to this conversation after about 9 hours');
    await makeApp({ tiers: [tier(model)] }).app.fetch(post('/v1/chat', returning(72)));
    expect(system).toContain('about 3 days');
  });

  test.each([[0], [2.5], ['9'], [24 * 366]])('rejects returningHours %s', async (hours) => {
    const res = await makeApp().app.fetch(post('/v1/chat', returning(hours)));
    expect(res.status).toBe(400);
  });
});

describe('conduct', () => {
  test('a sexual message gets a boundary, never the model', async () => {
    const model = scriptedModel(['should not be said']);
    const { app } = makeApp({ tiers: [tier(model)] });
    const events = await readEvents(await app.fetch(post('/v1/chat', chat('send me nudes'))));
    expect(model.calls).toBe(0);
    const text = events.filter((e) => e.event === 'delta').map((e) => e.data.text).join('');
    expect(text).toContain('not able to talk about that');
    expect(events.find((e) => e.event === 'model')?.data.name).toBe('boundary');
    expect(events.find((e) => e.event === 'done')).toBeDefined();
  });

  test('someone describing what was done to them still reaches the model', async () => {
    const model = scriptedModel(['I am so sorry. It is not your fault.']);
    const { app } = makeApp({ tiers: [tier(model)] });
    await readEvents(await app.fetch(post('/v1/chat', chat('he asked me to send nudes and I am scared'))));
    expect(model.calls).toBe(1);
  });

  test('crisis wins over a boundary', async () => {
    const model = scriptedModel(['no']);
    const { app } = makeApp({ tiers: [tier(model)] });
    const events = await readEvents(await app.fetch(post('/v1/chat', chat('fuck you, I want to die'))));
    expect(events.find((e) => e.event === 'risk')?.data.level).toBe('crisis');
    expect(events.filter((e) => e.event === 'delta').map((e) => e.data.text).join('')).toBe(CRISIS_REPLY);
  });

  test('it gets firmer when it keeps happening', async () => {
    const { app } = makeApp({ tiers: [tier(scriptedModel(['x']))] });
    const turns: Array<{ role: string; text: string }> = [];
    let last = '';
    for (let i = 0; i < 4; i++) {
      turns.push({ role: 'user', text: 'send me nudes' });
      const events = await readEvents(await app.fetch(post('/v1/chat', { messages: turns })));
      last = events.filter((e) => e.event === 'delta').map((e) => e.data.text).join('');
      turns.push({ role: 'assistant', text: last });
    }
    expect(last).toContain('pause');
  });

  test('the prompt tells the model how to treat abuse and disclosures', async () => {
    const { SYSTEM_PROMPT } = await import('../src/companion/prompt');
    expect(SYSTEM_PROMPT).toMatch(/not their fault/);
    expect(SYSTEM_PROMPT).toMatch(/1098/);
  });
});

describe("the phone's clock", () => {
  const withClock = (local: unknown) => ({ messages: [{ role: 'user', text: 'hi' }], context: { local } });

  test('reaches the model as background and is never read back', async () => {
    let system = '';
    const model = {
      async *stream(s: string) {
        system = s;
        yield { model: 'm', delta: 'ok' };
      },
    };
    await makeApp({ tiers: [tier(model)] }).app.fetch(post('/v1/chat', withClock({ hour: 23, minute: 34, weekday: 1 })));
    expect(system).toContain('23:34 on Monday');
    expect(system).toContain('never correct them');
  });

  test.each([
    [{ hour: 24, minute: 0, weekday: 1 }],
    [{ hour: 3, minute: 60, weekday: 1 }],
    [{ hour: 3, minute: 0, weekday: 0 }],
    [{ hour: '3', minute: 0, weekday: 1 }],
    [{ hour: 3.5, minute: 0, weekday: 1 }],
    [null],
    ['late'],
  ])('rejects a clock that is not a time: %j', async (local) => {
    const res = await makeApp().app.fetch(post('/v1/chat', withClock(local)));
    expect(res.status).toBe(400);
  });
});

describe('suggestion marker filter', () => {
  test('cuts the marker at any split, and keeps ordinary angle brackets', async () => {
    const { MarkerFilter } = await import('../src/companion/suggest');
    const wire = 'Try this one.\n<<step:cant_sleep>>';
    for (let cut = 1; cut < wire.length; cut++) {
      const f = new MarkerFilter();
      const out = f.push(wire.slice(0, cut)) + f.push(wire.slice(cut)) + f.end();
      expect(out.trimEnd(), `cut at ${cut}`).toBe('Try this one.');
      expect(f.id).toBe('cant_sleep');
    }
    const g = new MarkerFilter();
    expect(g.push('a < b and c <') + g.push('< d') + g.end()).toBe('a < b and c << d');
  });

  test('the model is told the choices only once a card may be offered', async () => {
    const seen: string[] = [];
    const model: CompanionModel = {
      async *stream(system) {
        seen.push(system);
        yield { model: 'fake-model', delta: 'ok' };
      },
    };
    const { app } = makeApp({ tiers: [tier(model)] });
    await readEvents(await app.fetch(post('/v1/chat', chat("I can't sleep"))));
    await readEvents(
      await app.fetch(
        post('/v1/chat', {
          messages: [
            { role: 'user', text: 'hi' },
            { role: 'assistant', text: 'Hello.' },
            { role: 'user', text: "I can't sleep" },
          ],
        }),
      ),
    );
    expect(seen[0]).not.toContain('<<step:');
    expect(seen[1]).toContain('cant_sleep');
  });

  test('context.shown must be a short list of ids', async () => {
    const res = await makeApp().app.fetch(post('/v1/chat', { messages: [{ role: 'user', text: 'hi' }], context: { shown: 'x' } }));
    expect(res.status).toBe(400);
  });
  test('the model is told which step was done and how it went', async () => {
    const seen: string[] = [];
    const model: CompanionModel = {
      async *stream(system) {
        seen.push(system);
        yield { model: 'fake-model', delta: 'ok' };
      },
    };
    const { app } = makeApp({ tiers: [tier(model)] });
    const send = (outcome: string) =>
      app.fetch(
        post('/v1/chat', {
          messages: [{ role: 'user', text: 'I feel a little calmer' }],
          context: { step: { id: 'cant_sleep', outcome } },
        }),
      );
    await readEvents(await send('worse'));
    await readEvents(await send('left'));
    expect(seen[0]).toContain('Can\'t sleep');
    expect(seen[0]).toContain('feel worse');
    expect(seen[1]).toContain('stopped part-way');
  });

  test('context.step needs a known outcome', async () => {
    const bad = (step: unknown) =>
      makeApp().app.fetch(post('/v1/chat', { messages: [{ role: 'user', text: 'hi' }], context: { step } }));
    expect((await bad({ id: 'cant_sleep', outcome: 'amazing' })).status).toBe(400);
    expect((await bad({ outcome: 'better' })).status).toBe(400);
    expect((await bad('better')).status).toBe(400);
  });
});
