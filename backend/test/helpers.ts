import { AuthError, type VerifyToken } from '../src/auth';
import { createApp, type Deps } from '../src/app';
import { MemoryQuota } from '../src/quota';
import type { Classifier } from '../src/safety/classifier';
import type { CompanionModel } from '../src/companion/gemini';

export const verifyToken: VerifyToken = async (t) => {
  if (t === 'good-alice') return { uid: 'alice', emailVerified: true };
  if (t === 'good-bob') return { uid: 'bob', emailVerified: true };
  if (t === 'unverified-carol') return { uid: 'carol', emailVerified: false };
  throw new AuthError('bad');
};

export const quietClassifier: Classifier = async () => ({ level: 'none', categories: [], ok: true });

export function scriptedModel(chunks: string[], model = 'fake-model'): CompanionModel & { calls: number } {
  const m = {
    calls: 0,
    async *stream() {
      m.calls++;
      for (const delta of chunks) yield { model, delta };
    },
  };
  return m;
}

export function makeApp(over: Partial<Deps> = {}) {
  const deps: Deps = {
    verifyToken,
    quota: new MemoryQuota(),
    classify: quietClassifier,
    model: scriptedModel(['Hello', ' there.']),
    limits: { chat: 5, safety: 5 },
    ...over,
  };
  return { app: createApp(deps), deps };
}

export function post(path: string, body: unknown, token = 'good-alice') {
  return new Request(`http://local${path}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${token}` },
    body: typeof body === 'string' ? body : JSON.stringify(body),
  });
}

/** Parse an SSE response into [{event, data}]. */
export async function readEvents(res: Response) {
  const text = await res.text();
  return text
    .split('\n\n')
    .map((block) => block.trim())
    .filter(Boolean)
    .map((block) => {
      const event = /^event: (.*)$/m.exec(block)?.[1] ?? 'message';
      const data = /^data: (.*)$/m.exec(block)?.[1] ?? '';
      return { event, data: JSON.parse(data) };
    });
}
