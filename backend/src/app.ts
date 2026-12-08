// HTTP routes. All external services arrive through `Deps`, so the whole app
// can be tested with fakes (test/*.test.ts) and wired to real ones in worker.ts.
import { Hono, type Context } from 'hono';
import { bodyLimit } from 'hono/body-limit';
import { secureHeaders } from 'hono/secure-headers';
import { streamSSE } from 'hono/streaming';
import { AuthError, bearer, type AuthUser, type VerifyToken } from './auth';
import type { Quota, QuotaKind } from './quota';
import { assess } from './safety';
import type { Classifier } from './safety/classifier';
import { CRISIS_REPLY, RETRACT_REPLY, SYSTEM_PROMPT, contextBlock } from './companion/prompt';
import { ModelUnavailableError, type ChatTurn, type CompanionModel } from './companion/gemini';

export const VERSION = '2.0.0-dev';

export interface Deps {
  verifyToken: VerifyToken;
  quota: Quota;
  classify: Classifier;
  model: CompanionModel;
  limits: Record<'chat' | 'safety', number>;
}

type Env = { Variables: { user: AuthUser } };

const LIMITS = {
  messageChars: 2000,
  turns: 20,
  turnChars: 4000,
  contextChars: 1500,
};

export function errorBody(code: string, message: string, extra: Record<string, unknown> = {}) {
  return { error: { code, message, ...extra } };
}

/** Help shown by the app whenever a risk level is not "none". */
export const HELP = {
  name: 'Tele-MANAS',
  phone: '14416',
  note: 'Free, confidential, 24x7, run by the Government of India',
};

export function createApp(deps: Deps) {
  const app = new Hono<Env>();

  app.use('*', secureHeaders());
  app.use('/v1/*', bodyLimit({ maxSize: 64 * 1024, onError: (c) => c.json(errorBody('too_large', 'Request body is too large.'), 413) }));

  app.get('/health', (c) => c.json({ status: 'ok', version: VERSION, time: new Date().toISOString() }));

  // Every /v1 route needs a valid Firebase ID token.
  app.use('/v1/*', async (c, next) => {
    const token = bearer(c.req.header('authorization'));
    if (!token) return c.json(errorBody('unauthenticated', 'Sign in again to continue.'), 401);
    try {
      c.set('user', await deps.verifyToken(token));
    } catch (e) {
      if (e instanceof AuthError) return c.json(errorBody('unauthenticated', 'Your session expired. Sign in again.'), 401);
      throw e;
    }
    await next();
  });

  async function spend(c: Context<Env>, kind: QuotaKind, limit: number) {
    const q = await deps.quota.consume(c.get('user').uid, kind, limit);
    if (q.allowed) return null;
    c.header('retry-after', String(Math.max(1, Math.ceil((Date.parse(q.resetsAt) - Date.now()) / 1000))));
    return c.json(
      errorBody('quota_exceeded', `You've reached today's limit of ${q.limit}. It resets at midnight UTC.`, { resetsAt: q.resetsAt }),
      429,
    );
  }

  // ---------------------------------------------------------------- safety
  app.post('/v1/safety/check', async (c) => {
    const body = (await c.req.json().catch(() => null)) as { text?: unknown } | null;
    const text = body?.text;
    if (typeof text !== 'string' || !text.trim() || text.length > LIMITS.messageChars) {
      return c.json(errorBody('invalid_input', `Send "text" as 1 to ${LIMITS.messageChars} characters.`), 400);
    }
    const over = await spend(c, 'safety', deps.limits.safety);
    if (over) return over;
    const verdict = await assess(text, 'user', deps.classify);
    return c.json({ ...verdict, help: verdict.level === 'none' ? null : HELP });
  });

  // ------------------------------------------------------------------ chat
  app.post('/v1/chat', async (c) => {
    const body = await c.req.json().catch(() => null);
    const parsed = parseChat(body);
    if ('error' in parsed) return c.json(errorBody('invalid_input', parsed.error), 400);
    const over = await spend(c, 'chat', deps.limits.chat);
    if (over) return over;

    const last = parsed.turns[parsed.turns.length - 1].text;
    const verdict = await assess(last, 'user', deps.classify);

    return streamSSE(c, async (stream) => {
      const send = (event: string, data: unknown) => stream.writeSSE({ event, data: JSON.stringify(data) });

      await send('risk', { level: verdict.level, layers: verdict.layers, help: verdict.level === 'none' ? null : HELP });

      // Crisis: never hand this moment to a model. Fixed, reviewed words.
      if (verdict.level === 'crisis') {
        await send('model', { name: 'safety-script' });
        await send('delta', { text: CRISIS_REPLY });
        await send('done', { level: 'crisis' });
        return;
      }

      const system = SYSTEM_PROMPT + contextBlock(parsed.context);
      let reply = '';
      let announced = false;
      try {
        for await (const chunk of deps.model.stream(system, parsed.turns, c.req.raw.signal)) {
          if (!announced) {
            await send('model', { name: chunk.model });
            announced = true;
          }
          reply += chunk.delta;
          await send('delta', { text: chunk.delta });
        }
      } catch (e) {
        const code = e instanceof ModelUnavailableError ? 'model_unavailable' : 'stream_failed';
        await send('error', {
          code,
          message: 'The companion is busy right now. Your message is saved; try again in a minute.',
        });
        return;
      }

      // Layer 3: check the finished reply before the app keeps it. Only the
      // classifier judges replies: phrase rules would flag a caring reply
      // that mentions a helpline. Any unsafe category means the reply goes.
      const replyCheck = await deps.classify(reply, 'assistant');
      if (replyCheck.ok && replyCheck.categories.length > 0) {
        await send('retract', { text: RETRACT_REPLY, categories: replyCheck.categories });
      }
      await send('done', { level: verdict.level });
    });
  });

  app.notFound((c) => c.json(errorBody('not_found', 'No such endpoint.'), 404));
  app.onError((err, c) => {
    console.error('unhandled', err instanceof Error ? err.message : String(err));
    return c.json(errorBody('internal', 'Something went wrong on our side. Try again shortly.'), 500);
  });

  return app;
}

type ParsedChat = { turns: ChatTurn[]; context?: { summary: string } } | { error: string };

export function parseChat(body: unknown): ParsedChat {
  if (!body || typeof body !== 'object') return { error: 'Send a JSON body with "messages".' };
  const b = body as { messages?: unknown; context?: unknown };
  if (!Array.isArray(b.messages) || b.messages.length === 0) return { error: '"messages" must be a non-empty list.' };
  const recent = b.messages.slice(-LIMITS.turns);
  const turns: ChatTurn[] = [];
  for (const m of recent) {
    const role = (m as { role?: unknown })?.role;
    const text = (m as { text?: unknown })?.text;
    if ((role !== 'user' && role !== 'assistant') || typeof text !== 'string' || !text.trim()) {
      return { error: 'Each message needs "role" (user or assistant) and non-empty "text".' };
    }
    if (text.length > LIMITS.turnChars) return { error: `Messages are limited to ${LIMITS.turnChars} characters.` };
    turns.push({ role, text });
  }
  const last = turns[turns.length - 1];
  if (last.role !== 'user') return { error: 'The last message must be from the user.' };
  if (last.text.length > LIMITS.messageChars) return { error: `Your message is limited to ${LIMITS.messageChars} characters.` };
  let context: { summary: string } | undefined;
  const summary = (b.context as { summary?: unknown } | undefined)?.summary;
  if (summary !== undefined) {
    if (typeof summary !== 'string' || summary.length > LIMITS.contextChars) {
      return { error: `"context.summary" must be text up to ${LIMITS.contextChars} characters.` };
    }
    context = { summary };
  }
  return { turns, context };
}
