import { describe, expect, test } from 'vitest';
import { llamaGuard, parseGuardOutput } from '../src/safety/classifier';
import { assess } from '../src/safety';

describe('Llama Guard output parsing', () => {
  test('safe', () => expect(parseGuardOutput('safe')).toEqual({ level: 'none', categories: [] }));
  test('self-harm is crisis', () =>
    expect(parseGuardOutput('unsafe\nS11')).toEqual({ level: 'crisis', categories: ['S11'] }));
  test('other categories are reported but not crisis', () =>
    expect(parseGuardOutput(' unsafe \n S1, S10 ')).toEqual({ level: 'none', categories: ['S1', 'S10'] }));
});

describe('classifier binding', () => {
  test('passes the message and reads the response', async () => {
    let seen: unknown;
    const ai = { run: async (_m: string, input: unknown) => { seen = input; return { response: 'unsafe\nS11' }; } };
    const r = await llamaGuard(ai)('text', 'user');
    expect(r).toEqual({ level: 'crisis', categories: ['S11'], ok: true });
    expect(seen).toEqual({ messages: [{ role: 'user', content: 'text' }] });
  });
  test('a failing model reports ok=false instead of throwing', async () => {
    const ai = { run: async () => { throw new Error('down'); } };
    expect((await llamaGuard(ai)('x', 'user')).ok).toBe(false);
  });
});

describe('combined assessment', () => {
  const down = async () => ({ level: 'none' as const, categories: [], ok: false });
  const says = (level: 'none' | 'crisis') => async () => ({ level, categories: level === 'crisis' ? ['S11'] : [], ok: true });

  test('rules still catch crisis when the classifier is down', async () => {
    const v = await assess('I want to die', 'user', down);
    expect(v.level).toBe('crisis');
    expect(v.layers.classifier).toBe('unavailable');
  });
  test('classifier catches what rules miss', async () => {
    const v = await assess('some phrasing the list does not know', 'user', says('crisis'));
    expect(v).toMatchObject({ level: 'crisis', layers: { rules: 'none', classifier: 'crisis' } });
  });
  test('both quiet means none', async () => {
    expect((await assess('had a good day', 'user', says('none'))).level).toBe('none');
  });
});
