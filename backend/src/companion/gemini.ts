// Gemini streaming client with a model fallback chain.
// A model is skipped when it fails before sending any text (quota, outage,
// retired model). Once text has started, a failure ends the reply instead:
// switching models mid-sentence would produce a confusing answer.

export interface ChatTurn {
  role: 'user' | 'assistant';
  text: string;
}

export interface StreamChunk {
  model: string;
  delta: string;
}

export interface CompanionModel {
  stream(system: string, turns: ChatTurn[], signal?: AbortSignal): AsyncGenerator<StreamChunk>;
}

export class ModelUnavailableError extends Error {
  constructor(public attempts: { model: string; status: number | string }[]) {
    super(`all models failed: ${attempts.map((a) => `${a.model}=${a.status}`).join(', ')}`);
  }
}

const RETRYABLE = new Set([404, 408, 429, 500, 502, 503, 504]);

export function geminiModel(
  apiKey: string,
  models: string[],
  fetchImpl: typeof fetch = fetch,
): CompanionModel {
  return {
    async *stream(system, turns, signal) {
      const attempts: { model: string; status: number | string }[] = [];
      for (const model of models) {
        let res: Response;
        try {
          res = await fetchImpl(
            `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:streamGenerateContent?alt=sse`,
            {
              method: 'POST',
              signal,
              headers: { 'content-type': 'application/json', 'x-goog-api-key': apiKey },
              body: JSON.stringify({
                systemInstruction: { parts: [{ text: system }] },
                contents: turns.map((t) => ({
                  role: t.role === 'assistant' ? 'model' : 'user',
                  parts: [{ text: t.text }],
                })),
                generationConfig: { temperature: 0.7, maxOutputTokens: 512 },
              }),
            },
          );
        } catch (e) {
          attempts.push({ model, status: 'network' });
          continue;
        }
        if (!res.ok || !res.body) {
          attempts.push({ model, status: res.status });
          if (RETRYABLE.has(res.status)) continue;
          throw new ModelUnavailableError(attempts);
        }
        yield* parseSse(res.body, model);
        return;
      }
      throw new ModelUnavailableError(attempts);
    },
  };
}

export async function* parseSse(body: ReadableStream<Uint8Array>, model: string): AsyncGenerator<StreamChunk> {
  const reader = body.pipeThrough(new TextDecoderStream()).getReader();
  let buffer = '';
  for (;;) {
    const { value, done } = await reader.read();
    if (value) buffer += value;
    let idx: number;
    while ((idx = buffer.indexOf('\n')) >= 0) {
      const line = buffer.slice(0, idx).trim();
      buffer = buffer.slice(idx + 1);
      if (!line.startsWith('data:')) continue;
      const payload = line.slice(5).trim();
      if (!payload || payload === '[DONE]') continue;
      try {
        const json = JSON.parse(payload);
        const parts = json?.candidates?.[0]?.content?.parts ?? [];
        const text = parts.map((p: { text?: string }) => p.text ?? '').join('');
        if (text) yield { model, delta: text };
      } catch {
        // ignore keep-alives and partial lines
      }
    }
    if (done) break;
  }
}
