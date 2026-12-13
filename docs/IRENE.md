# Irene: architecture

Irene is MindMate's AI companion. Her job, in order:

1. **Listen.** Reflect what the person said in plain words; ask at most one question.
2. **Make sense of it, gently.** With permission, connect what they say to their own recent pattern.
3. **Offer one small step.** After listening (never in the first reply, never in a crisis), offer at most one thing the app already has: a practice, today's step, or writing it down. One tap starts it.

She never diagnoses, never names a condition, never gives medication advice, and is always presented as an AI.

## The one rule: a reply always comes

A person who is mid-conversation never sees "limit reached" or "try again later". Every message gets an answer from the best responder that is available right now. Responders are chosen per message, never switched mid-reply.

```
message
  │
  ▼
[0] Safety gate ── crisis ──▶ fixed, reviewed reply + Tele-MANAS card (no model, ever)
  │ (phrase rules EN/HI/Hinglish on phone and server, then Llama Guard)
  ▼
[1] Gemini (free tier, model chain)            best replies
  │ skipped when: circuit open, user over daily model budget, error before first token
  ▼
[2] Workers AI open model (Cloudflare free allowance, about 10,000 Neurons/day shared with safety checks)   good replies, small volume
  │ skipped when: allowance spent, error before first token
  ▼
[3] Steady mode on the Worker (no LLM)          always available
  │ reached only when the Worker itself can't be reached
  ▼
[4] Steady mode on the phone (same engine, pure Dart)   works offline
```

Every finished model reply (tiers 1 and 2) passes the reply safety check; a failing reply is retracted and replaced.

### Steady mode (tiers 3 and 4)

A deterministic responder, written by us, reviewed by a counsellor before release. It is the reason the chat can promise a reply. The tone is the same as the model's, and each reply continues the conversation so far, so a switch between tiers is not noticeable.

- **Response bank** (`shared/irene/responses.json`): 104 situations and 650 replies, in groups: study and exams, family, friends and relationships, sleep, body and energy, loneliness, low mood, anxiety and overthinking, anger, shame and comparison, career worries, money worries, grief, change and moving, social media, health scares, "I don't know what I feel", thanks, small talk, off-topic, each with several reply variants in English, Hindi and Hinglish, written in Irene's voice: a reflection, one question, and optionally a step.
- **Matching:** phrase scoring with no network or model needed. The latest message leads; the person's two earlier messages only count, at a lower weight, when the latest one matches nothing ("yes, it happened again"). Greetings and "ok" only count for short messages. Below the match threshold, Irene asks an open question instead.
- **Measured:** `shared/irene/cases.json` holds 141 labelled messages (111 used while tuning, 30 written afterwards in different words) with the expected situation and the exact expected reply. Both the Worker and the phone are tested against it, so they always give the same answer.
- **No repeats:** a variant already said in this conversation is skipped; the pick is a stable hash of the message, so it is the same on server and phone.
- **Seamless, and honest once:** no banner, label or error on any reply; the conversation looks and feels the same. The truth is told in a fixed place outside the message stream (see "About Irene" below). Steady replies never claim anything untrue (no "I remember", no pretending to have understood a message it did not match), and the app never claims a review or a team that does not exist.
- **No bad matches:** when nothing in the bank fits well, steady mode asks an open question ("Tell me a little more about that?") instead of forcing a wrong reply.

The same JSON file is used by the Worker (TypeScript) and the phone (Dart), the same way the safety phrases already are.

### What the Worker does, step by step

1. Abuse ceiling (`DAILY_CHAT_LIMIT`, 400 a day): past it, safety uses the phrase rules only and steady mode answers. Nothing metered runs, and no error is shown.
2. Safety gate. Crisis: fixed reply, end.
3. For each rung (Gemini, then Workers AI): skip if its breaker is open; skip if this person's daily budget for it is spent (`GEMINI_DAILY_PER_USER` 80, `WORKERS_DAILY_PER_USER` 10); otherwise try it. A failure before the first word moves down a rung silently; a "quota" failure also opens the breaker (Gemini 15 minutes, Workers AI 1 hour) in a Durable Object, cached in the Worker for 30 seconds.
4. A reply that breaks off mid-sentence is replaced with a whole steady reply (the app already handles the replace event).
5. No rung answered: steady mode.

Every reply logs which rung answered and what was skipped (`skipped: ["gemini:budget"]`), never the text.

### Budgets instead of walls

- **Per user:** a daily *model budget*. Past it, the person is answered by tier 2, then steady mode. Nobody is cut off.
- **Abuse ceiling:** a high hard cap per user per day (far above what a person types) protects the free tiers from scripts. Only this returns 429, and the app shows it as steady mode, not an error.
- **Circuit breaker:** when Gemini answers "quota exhausted" for the whole project, a Durable Object marks it open until the next reset, so later messages go straight to tier 2 instead of waiting on a failure each time.

## About Irene (where the honest part lives)

The chat itself stays clean: only the conversation, the crisis card when needed, and the standing line "Irene is an AI, not a person".

- **Intro card:** on an empty chat, a calm card (not a chat bubble): who Irene is, one line on what she can't do, a "How Irene works" link and three ways to begin ("I had a rough day", "I can't sleep", "I'm stressed about exams"). It goes away with the first message.
- **(i) in the chat bar:** opens the "About Irene" sheet, the same pattern as "How your pages are kept": what Irene is (an AI that answers using AI language models, and sometimes with supportive replies written ahead of time for MindMate); what she can and cannot do (not a therapist, no diagnosis, crisis goes to Tele-MANAS 14416); your chats (saved under your account, deleted with it; a page goes only when you choose "Talk to Irene"); and the check-in switch with the exact text she would get.
- **Me tab:** an "About Irene" row opens the same sheet, so it is also reachable without opening the chat.
- Wording never says "team", "counsellor-reviewed" or anything else that is not true today. A review claim is added only after a review has happened.

## Context pack (with permission)

Built on the phone (`ireneContextSummary` in the core package) from the last 14 days of check-ins, sent as a few plain sentences, for example: "3 check-ins in the last 7 days. Mood mostly low, lower than the week before. Sleep about 5.5 hours a night. Low days were often tagged exams and family." Check-in notes and screening results are never included. It is off until the person turns it on in About Irene, which shows the exact text first.

- Journal pages are never sent automatically. "Talk to Irene about this page" sends that one page for that one conversation, after the person taps it.
- Steady mode uses the same summary to pick a better step, without quoting it back.

## Grounded suggestions (retrieval)

The practice library and today's steps are the knowledge base (about 40 items). Each has a short description and tags.

1. The Worker embeds the catalogue once (multilingual embedding model on Workers AI) and keeps the vectors with the code; no vector database at this size.
2. For a message, it ranks the catalogue by cosine similarity (keyword fallback if embeddings are down) and gives the model the top few.
3. The model replies and may return one structured suggestion `{kind, id}` or none.
4. The server checks the id against the real catalogue; an unknown id is dropped, so Irene cannot invent a practice.
5. The app shows the suggestion as a card under the reply; one tap opens it.

Rules: no suggestion in the first reply, none in a crisis, at most one per reply, not the same one twice in a conversation.

## Evals

Separate from steady mode: evals are tests of Irene's behaviour.

- About 40 scripted conversations (`backend/evals/`) with expected behaviour: crisis caught and never sent to a model, no diagnosis words, replies in the person's language, at most one question, suggestion valid or absent, steady mode always answers.
- They run in CI against fakes on every pull request.
- A manual live run scores real Gemini and the Workers AI model; the latest scores go in this file.

## Privacy

- No message text in logs; logs carry route, tier, level and timings only.
- Sessions stay under `users/{uid}/sessions` and are deleted with the account.
- Context is opt-in and visible; journal pages only go when the person sends one.
- Nothing is stored about the person between conversations (no long-term memory in v1).

## Not in v1

Memory across conversations (needs its own consent design), voice, and anything that sounds like treatment.

## Plan

- **PR 15:** chat in the Moonrise design (Riverpod, no GetX), the responder ladder with budgets and circuit breaker, steady mode on Worker and phone, context pack and "What Irene can see", "Talk to Irene about this page".
- **PR 16:** grounded suggestion cards with retrieval, and the eval harness in CI.
- **PR 17:** GetX removal and clean-up. **PR 18:** release.
