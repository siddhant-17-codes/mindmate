// Second rung of the reply ladder: an open model on Cloudflare Workers AI.
// It has its own free daily allowance (Neurons), separate from Gemini's quota.
import { ModelUnavailableError, type CompanionModel, type StreamChunk } from './gemini';

interface AiBinding {
  run(model: string, input: unknown): Promise<unknown>;
}

export const WORKERS_CHAT_MODEL = '@cf/meta/llama-3.1-8b-instruct';

/** True when the error says the account's daily free allowance is spent. */
export function isAllowanceError(e: unknown): boolean {
  const text = e instanceof Error ? e.message : String(e);
  return /4006|neuron|allocation|daily free|quota|rate limit|429/i.test(text);
}

export function workersAiModel(ai: AiBinding, model = WORKERS_CHAT_MODEL): CompanionModel {
  return {
    async *stream(system, turns) {
      let out: unknown;
      try {
        out = await ai.run(model, {
          stream: true,
          max_tokens: 400,
          temperature: 0.7,
          messages: [{ role: 'system', content: system }, ...turns.map((t) => ({ role: t.role, content: t.text }))],
        });
      } catch (e) {
        throw new ModelUnavailableError([{ model, status: isAllowanceError(e) ? 429 : 'error' }]);
      }
      if (!(out instanceof ReadableStream)) {
        const text = (out as { response?: unknown })?.response;
        if (typeof text === 'string' && text) {
          yield { model, delta: text };
          return;
        }
        throw new ModelUnavailableError([{ model, status: 'empty' }]);
      }
      yield* parseWorkersSse(out as ReadableStream<Uint8Array>, model);
    },
  };
}

/** Workers AI streams `data: {"response":"..."}` lines and ends with `data: [DONE]`. */
export async function* parseWorkersSse(body: ReadableStream<Uint8Array>, model: string): AsyncGenerator<StreamChunk> {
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
        const text = JSON.parse(payload)?.response;
        if (typeof text === 'string' && text) yield { model, delta: text };
      } catch {
        // partial or keep-alive line
      }
    }
    if (done) break;
  }
}
