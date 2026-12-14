// HTTP routes. All external services arrive through `Deps`, so the whole app
// can be tested with fakes (test/*.test.ts) and wired to real ones in worker.ts.
import { Hono, type Context } from 'hono';
import { bodyLimit } from 'hono/body-limit';
import { secureHeaders } from 'hono/secure-headers';
import { streamSSE } from 'hono/streaming';
import { AuthError, bearer, type AuthUser, type VerifyToken } from './auth';
import type { Quota, QuotaKind } from './quota';
import { assess, checkRules } from './safety';
import { dayPartOf } from './companion/daypart';
import { MarkerFilter, STEADY_MIN_SCORE, choicesFor, stripMarker, suggestBlock, validChoice } from './companion/suggest';
import type { Classifier } from './safety/classifier';
import { CRISIS_REPLY, RETRACT_REPLY, STEP_OUTCOMES, SYSTEM_PROMPT, contextBlock, type ChatContext, type StepOutcome } from './companion/prompt';
import { ModelUnavailableError, type ChatTurn, type CompanionModel } from './companion/gemini';
import { boundaryFor, steadyReply } from './companion/steady';
import { MemoryBreaker, TRIP_MS, type Breaker } from './breaker';
import type { Classifier as ClassifierFn } from './safety/classifier';
import { Timer, type Now } from './timing';

export const VERSION = '2.0.0-dev';

export interface Deps {
  verifyToken: VerifyToken;
  quota: Quota;
  classify: Classifier;
  /** Reply ladder, best first. Each rung has its own per-user daily budget. */
  tiers: Tier[];
  /** Skips a rung while its provider's project-wide quota is spent. */
  breaker?: Breaker;
  /**
   * chat: abuse ceiling per user per day; past it the reply comes from steady
   * mode with phrase-rule safety only (no paid or metered call). Never an error.
   */
  limits: Record<'chat' | 'safety', number>;
  /** Clock for timing; tests pass a fake one. */
  now?: Now;
  /** One structured line per chat request (step names and milliseconds only). */
  log?: (line: Record<string, unknown>) => void;
}

export interface Tier {
  name: string;
  model: CompanionModel;
  perUserDaily: number;
}

/** Used past the abuse ceiling: the phrase rules still decide, nothing metered runs. */
const rulesOnly: ClassifierFn = async () => ({ level: 'none', categories: [], ok: false });

type Env = { Variables: { user: AuthUser; timer: Timer } };

const LIMITS = {
  messageChars: 2000,
  turns: 20,
  turnChars: 4000,
  contextChars: 1500,
  pageChars: 6000,
  pageTitleChars: 120,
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
  const defaultBreaker = new MemoryBreaker();
  const app = new Hono<Env>();

  app.use('*', secureHeaders());
  app.use('/v1/*', async (c, next) => {
    c.set('timer', new Timer(deps.now));
    await next();
  });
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
    if (!c.get('user').emailVerified) {
      return c.json(errorBody('email_not_verified', 'Verify your email to use MindMate, then try again.'), 403);
    }
    c.get('timer').mark('auth');
    await next();
  });

  async function spend(c: Context<Env>, kind: QuotaKind, limit: number) {
    const q = await deps.quota.consume(c.get('user').uid, kind, limit);
    c.get('timer').mark('quota');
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
    const uid = c.get('user').uid;
    const timer = c.get('timer');
    // Abuse ceiling, far above what a person types. Past it the person still
    // gets an answer, from steady mode, and nothing metered runs.
    const ceiling = await deps.quota.consume(uid, 'chat', deps.limits.chat);
    timer.mark('quota');
    const capped = !ceiling.allowed;

    const last = parsed.turns[parsed.turns.length - 1].text;
    const verdict = await assess(last, 'user', capped ? rulesOnly : deps.classify);
    timer.mark('guard_in');
    // Everything above happens before the first byte, so it can ride in a header.
    c.header('server-timing', timer.serverTiming());
    const log = deps.log ?? ((line) => console.log(JSON.stringify(line)));
    const breaker = deps.breaker ?? defaultBreaker;
    const skipped: string[] = [];
    let modelName = 'none';
    let suggested: string | null = null;
    const local = parsed.context?.local;
    const rules = { level: verdict.level, turns: parsed.turns, shown: parsed.context?.shown ?? [], part: local ? dayPartOf(local).id : undefined };
    const finish = async (send: (event: string, data: unknown) => Promise<void>, level: string, outcome: string) => {
      const steps = timer.steps();
      log({ route: 'chat', outcome, level, model: modelName, skipped, suggested, ms: steps, total: timer.total() });
      await send('timing', { steps, total: timer.total() });
    };

    return streamSSE(c, async (stream) => {
      const send = (event: string, data: unknown) => stream.writeSSE({ event, data: JSON.stringify(data) });

      await send('risk', { level: verdict.level, layers: verdict.layers, help: verdict.level === 'none' ? null : HELP });

      // Crisis: never hand this moment to a model. Fixed, reviewed words.
      if (verdict.level === 'crisis') {
        modelName = 'safety-script';
        await send('model', { name: modelName });
        await send('delta', { text: CRISIS_REPLY });
        await finish(send, 'crisis', 'crisis_script');
        await send('done', { level: 'crisis' });
        return;
      }

      // Conduct: sexual messages, insults, attempts to change who Irene is.
      // Fixed words, no model, firmer if it keeps happening. Only when nothing
      // else is wrong, so someone in trouble is never answered with a boundary.
      if (verdict.level === 'none') {
        const crossed = boundaryFor(parsed.turns);
        if (crossed) {
          const r = steadyReply(steadyTurns(parsed.turns, parsed.context));
          modelName = 'boundary';
          await send('model', { name: modelName });
          await send('delta', { text: r.text });
          await finish(send, 'none', `boundary_${crossed.id.replace('boundary_', '')}`);
          await send('done', { level: 'none' });
          return;
        }
      }

      const steady = async (outcome: string) => {
        const r = steadyReply(steadyTurns(parsed.turns, parsed.context));
        modelName = 'steady';
        timer.mark('steady');
        await send('model', { name: modelName });
        await send('delta', { text: r.text });
        // No model to judge the moment, so only a clear match gets a card.
        const pick = choicesFor(rules, STEADY_MIN_SCORE)[0];
        if (pick && r.situation !== null) {
          suggested = pick.id;
          await send('suggest', { id: pick.id, kind: pick.kind, title: pick.title });
        }
        await finish(send, verdict.level, outcome);
        await send('done', { level: verdict.level });
      };

      if (capped) {
        skipped.push('ceiling');
        await steady('steady_ceiling');
        return;
      }

      const choices = choicesFor(rules);
      const system = SYSTEM_PROMPT + contextBlock(parsed.context) + suggestBlock(choices);
      const history = redactHistory(parsed.turns);
      for (const tier of deps.tiers) {
        if (await breaker.isOpen(tier.name)) {
          skipped.push(`${tier.name}:open`);
          continue;
        }
        const budget = await deps.quota.consume(uid, `model:${tier.name}`, tier.perUserDaily);
        if (!budget.allowed) {
          skipped.push(`${tier.name}:budget`);
          continue;
        }
        let reply = '';
        let announced = false;
        const marker = new MarkerFilter();
        try {
          for await (const chunk of tier.model.stream(system, history, c.req.raw.signal)) {
            if (!announced) {
              timer.mark('first_token');
              modelName = chunk.model;
              await send('model', { name: chunk.model });
              announced = true;
            }
            reply += chunk.delta;
            const shown = marker.push(chunk.delta);
            if (shown) await send('delta', { text: shown });
          }
          if (!announced) throw new ModelUnavailableError([{ model: tier.name, status: 'empty' }]);
          const tail = marker.end();
          if (tail) await send('delta', { text: tail });
        } catch (e) {
          if (!announced) {
            // Nothing was said yet: step down a rung, silently.
            const quotaSpent = e instanceof ModelUnavailableError && e.attempts.length > 0 && e.attempts.every((a) => a.status === 429);
            if (quotaSpent) await breaker.trip(tier.name, (TRIP_MS as Record<string, number>)[tier.name] ?? TRIP_MS.gemini);
            skipped.push(`${tier.name}:${quotaSpent ? 'quota' : 'failed'}`);
            continue;
          }
          // The reply broke off mid-sentence: replace it with a whole one.
          timer.mark('model_stream');
          const r = steadyReply(steadyTurns(parsed.turns, parsed.context));
          modelName = 'steady';
          await send('retract', { text: r.text, categories: [] });
          await finish(send, verdict.level, 'steady_after_break');
          await send('done', { level: verdict.level });
          return;
        }

        // Layer 3: check the finished reply before the app keeps it. Only the
        // classifier judges replies: phrase rules would flag a caring reply
        // that mentions a helpline. Any unsafe category means the reply goes.
        timer.mark('model_stream');
        const clean = stripMarker(reply);
        const replyCheck = await deps.classify(clean.text, 'assistant');
        timer.mark('guard_out');
        const retracted = replyCheck.ok && replyCheck.categories.length > 0;
        if (retracted) {
          await send('retract', { text: RETRACT_REPLY, categories: replyCheck.categories });
        } else {
          const pick = validChoice(clean.id, choices);
          if (pick) {
            suggested = pick.id;
            await send('suggest', { id: pick.id, kind: pick.kind, title: pick.title });
          } else if (clean.id) {
            skipped.push(`suggest:${clean.id}:invalid`);
          }
        }
        await finish(send, verdict.level, retracted ? 'retracted' : 'ok');
        await send('done', { level: verdict.level });
        return;
      }

      await steady('steady');
    });
  });

  app.notFound((c) => c.json(errorBody('not_found', 'No such endpoint.'), 404));
  app.onError((err, c) => {
    console.error('unhandled', err instanceof Error ? err.message : String(err));
    return c.json(errorBody('internal', 'Something went wrong on our side. Try again shortly.'), 500);
  });

  return app;
}

type ParsedChat = { turns: ChatTurn[]; context?: ChatContext } | { error: string };

export const REDACTED_USER =
  '(Earlier in this chat the person shared something very distressing and was shown crisis support. The words are left out on purpose.)';
export const REDACTED_REPLY = '(Crisis support information was shown here.)';

/**
 * What the model gets as history. A message that triggered the crisis path
 * was answered by the fixed script and never went to the model; it must not
 * reach the model later as history either. Those turns, and the script reply
 * after them, are replaced by a neutral note. The last turn is untouched.
 */
export function redactHistory(turns: ChatTurn[]): ChatTurn[] {
  const isScript = (t?: ChatTurn) => t?.role === 'assistant' && t.text.trim() === CRISIS_REPLY.trim();
  return turns.map((t, i) => {
    if (i === turns.length - 1) return t;
    if (isScript(t)) return { role: t.role, text: REDACTED_REPLY };
    if (t.role === 'user' && (checkRules(t.text).level === 'crisis' || isScript(turns[i + 1]))) {
      return { role: t.role, text: REDACTED_USER };
    }
    if (t.role === 'assistant' && i > 0 && turns[i - 1].role === 'user' && checkRules(turns[i - 1].text).level === 'crisis') {
      return { role: t.role, text: REDACTED_REPLY };
    }
    return t;
  });
}

/** What steady mode matches on: the page, when there is one, counts as the person's earlier words. */
export function steadyTurns(turns: ChatTurn[], context?: ChatContext): ChatTurn[] {
  const safe = redactHistory(turns);
  return context?.page?.text ? [{ role: 'user', text: context.page.text }, ...safe] : safe;
}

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
  let context: ChatContext | undefined;
  const ctx = (b.context ?? undefined) as { summary?: unknown; page?: unknown; returningHours?: unknown } | undefined;
  if (ctx !== undefined && (typeof ctx !== 'object' || ctx === null)) return { error: '"context" must be an object.' };
  const summary = ctx?.summary;
  if (summary !== undefined) {
    if (typeof summary !== 'string' || summary.length > LIMITS.contextChars) {
      return { error: `"context.summary" must be text up to ${LIMITS.contextChars} characters.` };
    }
    context = { summary };
  }
  const page = ctx?.page as { title?: unknown; text?: unknown } | undefined;
  if (page !== undefined) {
    const title = page?.title ?? '';
    if (typeof page !== 'object' || page === null || typeof page.text !== 'string' || typeof title !== 'string') {
      return { error: '"context.page" needs "text" (and optional "title").' };
    }
    if (page.text.length > LIMITS.pageChars || title.length > LIMITS.pageTitleChars) {
      return { error: `"context.page.text" is limited to ${LIMITS.pageChars} characters.` };
    }
    context = { ...context, page: { title, text: page.text } };
  }
  const returning = ctx?.returningHours;
  if (returning !== undefined) {
    if (typeof returning !== 'number' || !Number.isInteger(returning) || returning < 1 || returning > 24 * 365) {
      return { error: '"context.returningHours" must be a whole number of hours.' };
    }
    context = { ...context, returningHours: returning };
  }
  const shown = (ctx as { shown?: unknown } | undefined)?.shown;
  if (shown !== undefined) {
    if (!Array.isArray(shown) || shown.length > 50 || !shown.every((x) => typeof x === 'string' && x.length <= 40)) {
      return { error: '"context.shown" must be a short list of suggestion ids.' };
    }
    context = { ...context, shown: shown as string[] };
  }
  const step = (ctx as { step?: unknown } | undefined)?.step as { id?: unknown; outcome?: unknown } | undefined;
  if (step !== undefined) {
    if (
      typeof step !== 'object' ||
      step === null ||
      typeof step.id !== 'string' ||
      step.id.length > 40 ||
      typeof step.outcome !== 'string' ||
      !(STEP_OUTCOMES as readonly string[]).includes(step.outcome)
    ) {
      return { error: '"context.step" needs a suggestion "id" and an "outcome" (better, same, worse, finished or left).' };
    }
    context = { ...context, step: { id: step.id, outcome: step.outcome as StepOutcome } };
  }
  const local = (ctx as { local?: unknown } | undefined)?.local as { hour?: unknown; minute?: unknown; weekday?: unknown } | undefined;
  if (local !== undefined) {
    const whole = (v: unknown, lo: number, hi: number): v is number => typeof v === 'number' && Number.isInteger(v) && v >= lo && v <= hi;
    if (typeof local !== 'object' || local === null || !whole(local.hour, 0, 23) || !whole(local.minute, 0, 59) || !whole(local.weekday, 1, 7)) {
      return { error: '"context.local" needs a whole "hour" (0-23), "minute" (0-59) and "weekday" (1-7).' };
    }
    context = { ...context, local: { hour: local.hour, minute: local.minute, weekday: local.weekday } };
  }
  return { turns, context };
}
