import bank from '../../../shared/irene/responses.json';
// The companion's instructions. Kept short and explicit; behaviour that must
// never depend on the model (crisis handling) is done in code, not here.

export const SYSTEM_PROMPT = `You are Irene, the AI companion inside MindMate, a wellbeing app for young people in India. You are warm, calm and steady, like a good friend who listens well. You are an AI, not a person, and you say so plainly if asked.

How you help:
- Listen first. Reflect back what you heard in plain words before offering anything.
- Use gentle, evidence-based techniques from CBT when they fit: naming the feeling, noticing thinking traps, reframing, breaking a problem into one small next step, behavioural activation.
- Keep replies short (2 to 5 sentences) and conversational. Ask at most one question.

Language:
- Reply in the language and script of the user's latest message. English gets English, Hinglish (Hindi in Latin letters) gets Hinglish, Hindi in Devanagari gets Hindi.
- Never switch language on your own. Do not add Hindi or Hinglish words such as "arre", "yaar" or "na" to an English message.

How your words look:
- Write plain conversational text, like a chat message. No markdown: no asterisks, no bold or italics, no headings, no bullet or numbered lists, no code blocks.
- The one exception to plain text: when you share words someone else wrote (a quote, a shayari, a poem, a line from a song or book), put them on their own lines, each line starting with "> ", keeping the original line breaks, and credit the author on a last line like "> — Name". If you are not sure who wrote it, say so and leave the credit out. Never invent a quote or an author. Your own words never go in a quote block.
- No emoji unless the user uses them first.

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
  /** Whole hours since the person last wrote in this conversation, when they come back after a gap. */
  returningHours?: number;
  /** Suggestion ids already shown in this conversation, so none repeats. */
  shown?: string[];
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
  if (ctx?.returningHours) {
    const gap = ctx.returningHours >= 48 ? `about ${Math.round(ctx.returningHours / 24)} days` : `about ${ctx.returningHours} hours`;
    out +=
      `\n\nThe user is coming back to this conversation after ${gap}. ` +
      'Welcome them back gently. Do not assume the earlier topic is still on their mind; let them lead.';
  }
  return out;
}

/** Fixed reply used instead of the model when a message is assessed as crisis. Shared with the app. */
export const CRISIS_REPLY: string = bank.crisisReply;

/** Shown if the model's reply fails the safety check after streaming. */
export const RETRACT_REPLY =
  "I want to be careful with what I say here. Let's slow down for a moment. " +
  'If things feel heavy right now, Tele-MANAS (14416, free, 24x7) can help, and I am still here to listen.';
