import { describe, expect, test } from 'vitest';
import { ModelUnavailableError, geminiModel, parseSse } from '../src/companion/gemini';

function sse(texts: string[], splitAt?: number) {
  const body = texts
    .map((t) => `data: ${JSON.stringify({ candidates: [{ content: { parts: [{ text: t }] } }] })}\r\n\r\n`)
    .join('');
  const enc = new TextEncoder();
  const parts = splitAt ? [body.slice(0, splitAt), body.slice(splitAt)] : [body];
  return new ReadableStream<Uint8Array>({
    start(c) {
      parts.forEach((p) => c.enqueue(enc.encode(p)));
      c.close();
    },
  });
}

async function collect(gen: AsyncGenerator<{ model: string; delta: string }>) {
  const out: { model: string; delta: string }[] = [];
  for await (const x of gen) out.push(x);
  return out;
}

describe('SSE parsing', () => {
  test('joins text across events, even when a line is split between reads', async () => {
    const out = await collect(parseSse(sse(['Hel', 'lo'], 30), 'm'));
    expect(out.map((o) => o.delta).join('')).toBe('Hello');
  });
});

describe('model fallback chain', () => {
  test('skips a rate-limited model and uses the next', async () => {
    const tried: string[] = [];
    const fetchImpl = (async (url: string) => {
      const model = decodeURIComponent(url.split('/models/')[1].split(':')[0]);
      tried.push(model);
      return model === 'first' ? new Response('quota', { status: 429 }) : new Response(sse(['ok']));
    }) as unknown as typeof fetch;
    const out = await collect(geminiModel('k', ['first', 'second'], fetchImpl).stream('sys', [{ role: 'user', text: 'hi' }]));
    expect(tried).toEqual(['first', 'second']);
    expect(out).toEqual([{ model: 'second', delta: 'ok' }]);
  });

  test('sends the key in a header, never the URL', async () => {
    let seen: { url: string; init: RequestInit } | undefined;
    const fetchImpl = (async (url: string, init: RequestInit) => {
      seen = { url, init };
      return new Response(sse(['x']));
    }) as unknown as typeof fetch;
    await collect(geminiModel('secret-key', ['m'], fetchImpl).stream('sys', [{ role: 'user', text: 'hi' }]));
    expect(seen!.url).not.toContain('secret-key');
    expect((seen!.init.headers as Record<string, string>)['x-goog-api-key']).toBe('secret-key');
    const body = JSON.parse(seen!.init.body as string);
    expect(body.systemInstruction.parts[0].text).toBe('sys');
    expect(body.contents[0]).toEqual({ role: 'user', parts: [{ text: 'hi' }] });
  });

  test('maps assistant turns to the model role', async () => {
    let body: { contents: { role: string }[] } | undefined;
    const fetchImpl = (async (_u: string, init: RequestInit) => {
      body = JSON.parse(init.body as string);
      return new Response(sse(['x']));
    }) as unknown as typeof fetch;
    await collect(geminiModel('k', ['m'], fetchImpl).stream('s', [
      { role: 'user', text: 'a' }, { role: 'assistant', text: 'b' }, { role: 'user', text: 'c' },
    ]));
    expect(body!.contents.map((c) => c.role)).toEqual(['user', 'model', 'user']);
  });

  test('throws when every model fails', async () => {
    const fetchImpl = (async () => new Response('down', { status: 503 })) as unknown as typeof fetch;
    await expect(collect(geminiModel('k', ['a', 'b'], fetchImpl).stream('s', [{ role: 'user', text: 'hi' }])))
      .rejects.toBeInstanceOf(ModelUnavailableError);
  });

  test('does not retry on a bad request', async () => {
    let calls = 0;
    const fetchImpl = (async () => { calls++; return new Response('bad', { status: 400 }); }) as unknown as typeof fetch;
    await expect(collect(geminiModel('k', ['a', 'b'], fetchImpl).stream('s', [{ role: 'user', text: 'hi' }])))
      .rejects.toBeInstanceOf(ModelUnavailableError);
    expect(calls).toBe(1);
  });
});
