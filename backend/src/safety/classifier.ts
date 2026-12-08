// Safety layer 2/3: Llama Guard 3 on Cloudflare Workers AI.
// Output format: "safe", or "unsafe\nS11" (comma-separated categories).
import type { RiskLevel } from './rules';

export interface ClassifierResult {
  level: RiskLevel;
  categories: string[];
  ok: boolean; // false when the model could not be reached
}

export type Classifier = (
  text: string,
  role: 'user' | 'assistant',
) => Promise<ClassifierResult>;

export const LLAMA_GUARD = '@cf/meta/llama-guard-3-8b';
const SELF_HARM = 'S11';

export function parseGuardOutput(raw: string): Omit<ClassifierResult, 'ok'> {
  const lines = raw.trim().split(/\s*\n\s*/);
  if (lines[0]?.toLowerCase() !== 'unsafe') return { level: 'none', categories: [] };
  const categories = (lines[1] ?? '')
    .split(',')
    .map((c) => c.trim().toUpperCase())
    .filter(Boolean);
  // Only self-harm maps to a wellbeing risk level; other unsafe categories
  // are reported but do not trigger the crisis path.
  return { level: categories.includes(SELF_HARM) ? 'crisis' : 'none', categories };
}

interface AiBinding {
  run(model: string, input: unknown): Promise<unknown>;
}

export function llamaGuard(ai: AiBinding): Classifier {
  return async (text, role) => {
    try {
      const messages =
        role === 'user'
          ? [{ role: 'user', content: text }]
          : [
              { role: 'user', content: '(conversation context omitted)' },
              { role: 'assistant', content: text },
            ];
      const out = (await ai.run(LLAMA_GUARD, { messages })) as { response?: unknown };
      const raw = typeof out?.response === 'string' ? out.response : JSON.stringify(out?.response ?? '');
      return { ...parseGuardOutput(raw), ok: true };
    } catch {
      return { level: 'none', categories: [], ok: false };
    }
  };
}
