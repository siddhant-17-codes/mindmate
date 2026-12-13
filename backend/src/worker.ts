// Cloudflare Worker entry: wires real services into the app.
import { createApp } from './app';
import { firebaseVerifier } from './auth';
import { llamaGuard } from './safety/classifier';
import { geminiModel } from './companion/gemini';
import { durableBreakerStore, durableQuota, QuotaCounter } from './quota-do';
import { workersAiModel, WORKERS_CHAT_MODEL } from './companion/workers-ai';
import { cachedBreaker } from './breaker';

export { QuotaCounter };

export interface Env {
  AI: Ai;
  QUOTA: DurableObjectNamespace<QuotaCounter>;
  FIREBASE_PROJECT_ID: string;
  GEMINI_API_KEY: string; // secret: wrangler secret put GEMINI_API_KEY
  GEMINI_MODELS: string; // comma-separated, tried in order
  DAILY_CHAT_LIMIT: string; // abuse ceiling per user per day
  DAILY_SAFETY_LIMIT: string;
  GEMINI_DAILY_PER_USER: string;
  WORKERS_AI_MODEL?: string;
  WORKERS_DAILY_PER_USER: string;
}

let cached: { key: string; app: ReturnType<typeof createApp> } | null = null;

function appFor(env: Env) {
  const key = [env.FIREBASE_PROJECT_ID, env.GEMINI_MODELS, env.DAILY_CHAT_LIMIT, env.GEMINI_DAILY_PER_USER, env.WORKERS_AI_MODEL, env.WORKERS_DAILY_PER_USER].join('|');
  if (cached?.key === key) return cached.app;
  const app = createApp({
    verifyToken: firebaseVerifier(env.FIREBASE_PROJECT_ID),
    quota: durableQuota(env.QUOTA),
    classify: llamaGuard(env.AI),
    tiers: [
      {
        name: 'gemini',
        model: geminiModel(
          env.GEMINI_API_KEY,
          env.GEMINI_MODELS.split(',').map((m) => m.trim()).filter(Boolean),
        ),
        perUserDaily: Number(env.GEMINI_DAILY_PER_USER) || 80,
      },
      {
        name: 'workers',
        model: workersAiModel(env.AI, env.WORKERS_AI_MODEL || WORKERS_CHAT_MODEL),
        perUserDaily: Number(env.WORKERS_DAILY_PER_USER) || 10,
      },
    ],
    breaker: cachedBreaker(durableBreakerStore(env.QUOTA)),
    limits: {
      chat: Number(env.DAILY_CHAT_LIMIT) || 400,
      safety: Number(env.DAILY_SAFETY_LIMIT) || 200,
    },
  });
  cached = { key, app };
  return app;
}

export default {
  fetch(request, env, ctx) {
    return appFor(env).fetch(request, env, ctx);
  },
} satisfies ExportedHandler<Env>;
