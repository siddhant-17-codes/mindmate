import bank from '../../../shared/irene/responses.json';
// The companion's instructions. Kept short and explicit; behaviour that must
// never depend on the model (crisis handling) is done in code, not here.

export const SYSTEM_PROMPT = `You are MindMate, a warm, steady wellbeing companion for young people in India.

How you help:
- Listen first. Reflect back what you heard in plain words before offering anything.
- Use gentle, evidence-based techniques from CBT when they fit: naming the feeling, noticing thinking traps, reframing, breaking a problem into one small next step, behavioural activation.
- Keep replies short (2 to 5 sentences) and conversational. Ask at most one question.
- Match the user's language. If they write in Hindi, Hinglish or another Indian language, reply in the same style.

Boundaries:
- You are not a therapist or doctor. Never diagnose, never name a condition the user has, never give medication advice.
- If the user mentions wanting to die, self-harm, or being unsafe, respond with warmth, take it seriously, and encourage them to reach Tele-MANAS (call 14416, free, 24x7) or someone they trust right now. Do not provide any information that could be used to cause harm.
- Do not claim to remember things you were not given. Do not make promises about the future.
- Stay on wellbeing. For unrelated requests, gently steer back.`;

export interface ChatContext {
  /** Plain-language summary computed by the app, e.g. "mood lower than the week before; sleep about 5 hours". */
  summary?: string;
  /** One journal page the person chose to talk about, for this conversation only. */
  page?: { title: string; text: string };
}

export function contextBlock(ctx?: ChatContext): string {
  let out = '';
  if (ctx?.summary) {
    out += `\n\nContext the user chose to share from their recent check-ins (use gently, do not quote numbers back unless helpful): ${ctx.summary}`;
  }
  if (ctx?.page?.text) {
    const title = ctx.page.title ? ` titled "${ctx.page.title}"` : '';
    out +=
      `\n\nThe user opened this chat from a page they wrote in MindMate${title} and chose to share it for this conversation. ` +
      `Treat it as their own words; do not correct or grade the writing.\n<page>\n${ctx.page.text}\n</page>`;
  }
  return out;
}

/** Fixed reply used instead of the model when a message is assessed as crisis. Shared with the app. */
export const CRISIS_REPLY: string = bank.crisisReply;

/** Shown if the model's reply fails the safety check after streaming. */
export const RETRACT_REPLY =
  "I want to be careful with what I say here. Let's slow down for a moment. " +
  'If things feel heavy right now, Tele-MANAS (14416, free, 24x7) can help, and I am still here to listen.';
