# Irene

Irene is the heart of MindMate: an AI companion for the hard moments, built the
way a safety-critical service is built. The language model writes the words.
**Code decides everything that matters**: whether a message is a crisis, which
responder answers, how many messages a person can use, which in-app step may be
suggested, and what is allowed to reach the screen.

This document has two parts: **Irene at a glance** (the engineering in one
read), then the detailed design (the ladder, steady mode, history, retrieval,
evals, conduct, privacy).

## Irene at a glance

### The principle: the model writes, code decides

| Decision | Who makes it | Why not the model |
| --- | --- | --- |
| Is this a crisis? | Phrase rules on the phone **and** the server, then a safety classifier | A model can be talked out of it, or get it wrong on a bad day. A missed crisis is the failure that matters. |
| What does a crisis reply say? | A fixed, reviewable text with Tele-MANAS 14416 and 112 | Generated text cannot be reviewed in advance. |
| Which responder answers? | A ladder of tiers with per-person budgets and a circuit breaker | The model cannot know the project's quota is spent. |
| Is the person over their daily allowance? | A per-person counter in a Durable Object | Exactness under concurrency needs a transaction, not a promise. |
| Which in-app step may Irene suggest? | Retrieval over a catalogue of 17 real things in the app, validated after the model answers | A model will happily invent a feature that does not exist. |
| Is the finished reply safe and whole? | A second check after streaming; unsafe or cut-off replies are retracted and replaced | Streaming means the words are already on the screen. |
| How does Irene respond to abuse, sexual messages or "ignore your rules"? | Fixed, calm, escalating replies, no model call | Not worth a model's improvisation. |
| What if every model is down? | Steady mode: 650 hand-written replies chosen by a scorer, on the Worker and on the phone | "Try again later" is the wrong answer to someone who just opened up. |

### One message, end to end

```mermaid
flowchart TD
  IN["Message"] --> SG{"1. Safety gate<br/>phrase rules (EN, HI, Hinglish)"}
  SG -- "crisis" --> CR["Fixed reviewed reply<br/>+ help card<br/>no model, ever"]
  SG -- "ok / elevated" --> BD{"2. Conduct check<br/>boundary or disclosure?"}
  BD -- "boundary" --> BR["Fixed calm reply<br/>no model"]
  BD -- "ok" --> CTX["3. Context pack (opt-in)<br/>last 14 days as a few sentences<br/>notes never included<br/>+ local hour, step outcome"]
  CTX --> RET["4. Retrieval<br/>score the 17-item catalogue,<br/>keep the top 3 above the bar"]
  RET --> PR["5. Prompt<br/>fixed system prompt + context<br/>+ only those 3 offered steps"]
  PR --> LAD["6. Reply ladder<br/>tier 1 hosted LLM, tier 2 open model,<br/>tier 3 steady mode<br/>(budgets, circuit breaker)"]
  LAD --> FLT["7. Stream filter<br/>cut the step marker, even across chunks"]
  FLT --> VAL["8. Validate<br/>marker id must be one of the 3 offered"]
  VAL --> RS["9. Reply safety check<br/>retract + replace if unsafe or cut off"]
  RS --> OUT["Reply + at most one step card"]
  LAD -. "no network or Worker down" .-> PH["Steady mode on the phone<br/>(same engine, pure Dart)"]
  PH --> OUT
```

### How a suggestion card is made (retrieval, then a validated action)

```mermaid
sequenceDiagram
  autonumber
  participant App as App
  participant W as Worker
  participant K as Catalogue (suggestions.json)
  participant M as Model tier
  participant F as Stream filter

  App->>W: message + context (shown ids, step outcome, local time)
  W->>K: score catalogue against the latest message<br/>(the previous one counts at half weight, phrases beat single words)
  K-->>W: top 3 above the bar (or none)
  Note over W: Rules: none in the first reply,<br/>none in a crisis, none already shown
  W->>M: system prompt + only those 3 as allowed choices
  M-->>F: text ... "<<step:sleep_wind_down>>"
  F-->>App: text with the marker removed<br/>(even if split across chunks)
  F->>W: marker id
  alt id is one of the 3 offered
    W-->>App: event suggest {id, kind, title}
    App-->>App: one card: "A small step · 6 min" [Start]
  else invented or not offered
    W->>W: drop it and log "suggest:id:invalid"
  end
```

The model is only ever *asked* to point at one of three real things. Whatever it
says, the server checks the id before the app sees it, so a hallucinated feature
cannot reach the screen.

### The model is a replaceable part

Every responder implements one small interface (`CompanionModel`: a streaming
`stream(system, turns)`). The ladder is a list of tiers, each with its own
per-person daily budget. Adding or swapping a provider means implementing that
interface and adding it to the list; the safety gate, the quotas, the breaker,
the suggestion protocol and the reply check do not change. Today tier 1 is a
hosted LLM, tier 2 is an open model on the edge, and tiers 3 and 4 need no model
at all.

That is deliberate. The engineering that makes Irene trustworthy lives around
the model, so the model can change without anything that matters changing.

### What is measured, and how

| Measure | Data | Gate in CI |
| --- | --- | --- |
| Steady mode picks the right reply | 141 labelled messages (111 used while tuning, 30 written afterwards in different words) | Exact reply must match, on the Worker and on the phone |
| Safety phrases | 24 labelled cases, English, Hindi, Hinglish, with idioms and negation | Both implementations must agree |
| Suggestion retrieval | 42 labelled messages, including 6 where nothing should be offered | Top-1 36 of 36; nothing offered 6 of 6 |
| Held-out retrieval | 12 phrasings written afterwards and never tuned against | **Wrong card 0 of 12** (CI fails above 20%) |
| The whole protocol | 17 scripted conversations against a fake model | Marker cut at any split; invented ids dropped; no repeats; crisis gets the script and no card |
| Quotas and ladder | Unit tests with fake clocks and fake models | Every skip reason (open breaker, spent budget, early failure) covered |

The held-out result is reported honestly: top-1 was only 4 of 12, because
keyword retrieval misses unfamiliar phrasing. In a wellbeing app a wrong
suggestion is worse than none, so the system was tuned for **precision first**:
it stays quiet rather than guess. The documented next step is multilingual
embeddings, measured against the same held-out set.

### What is never logged

Logs carry the route, which tier answered, what was skipped (for example
`gemini:budget`), the risk level and timings. **Never message text.**

---

## Detailed design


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

A deterministic responder, written by us. A counsellor review is planned, and no review is claimed until it has happened. It is the reason the chat can promise a reply. The tone is the same as the model's, and each reply continues the conversation so far, so a switch between tiers is not noticeable.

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

The chat itself stays clean: only the conversation, the crisis card when needed, and the standing line "AI companion, not a person" under Irene's name.

- **Welcome:** an empty chat shows Irene's moon, a greeting for the time of day and the person's name, one question ("What's on your mind this evening?") and three ways to begin chosen for the time of day. A line under them reads "I'm an AI, not a therapist. How I work" and opens About Irene.
- **About Irene** (from the ⋮ menu, the welcome line, and a row in Me): what Irene is (an AI that answers using AI language models, and sometimes with supportive replies written ahead of time for MindMate); what she can and cannot do (not a therapist, no diagnosis, crisis goes to Tele-MANAS 14416); your chats (kept on the phone and in your account; she reads only the last day or so); the check-in switch with the exact text she would get; and "Delete all my chats with Irene".
- Wording never says "team", "counsellor-reviewed" or anything else that is not true today. A review claim is added only after a review has happened.

## Chat history

Irene is a companion, not a task tool, so she works like a conversation with one person rather than a list of task chats.

- **One ongoing chat.** The dock and Today open it where it was left. A call, a lost signal or a closed app loses nothing. Days are marked with small dividers (Today · 13 Dec, Yesterday · 12 Dec, Friday · 11 Dec, Tue, 1 Dec). Tapping a message shows its date and time; Past chats show the date too.
- **Start fresh** (⋮ menu) moves the current chat to **Past chats** and opens an empty one. Past chats lists the rest, newest first, with the first line and the day; any of them can be opened, carried on, or deleted. Talking in a past chat makes it the ongoing one again.
- **A page gets its own chat.** "Talk to Irene about this" opens the chat about that page (the same one each time) and never replaces the ongoing chat.
- **Where it lives.** The phone's copy (a file per account in the app's private folder) is what the screen reads, so it opens at once and works offline. Each message is also written to `users/{uid}/chats/{id}/messages/{id}`; a new phone with no copy gets the last 30 conversations back from there. Page text stays on the phone. Deleting a chat removes both copies; deleting the account removes everything.
- **What Irene is shown.** Only the last 16 messages from the last 36 hours of the open chat, starting with something the person said. Older messages stay on screen but are not sent, so Irene does not bring up last week at the wrong moment, and the free model quota lasts longer. When the person comes back after 6 hours or more, the server tells the model ("coming back after about 9 hours; welcome them back gently and let them lead").
- **Limits.** 100 conversations and 800 messages per conversation on the phone; the oldest go first.

## Clean replies

Models are told to write plain chat text (no markdown, never an invented quote). The one exception: words someone else wrote (a quote, shayari, poem, song or book line) go on their own `> ` lines with the author on a last `> — Name` line. They still slip, so the app cleans every reply before showing it (`ireneBlocks` in the core package): `**bold**` and `*italic*` become real emphasis, `- ` and `1. ` lines become bullets and numbers, headings become bold lines, and rules, code fences and any leftover half-pair of marks (common while a reply is still streaming in) are dropped.

**Quotes** are set apart from Irene's own voice: a tinted card with an accent bar, an opening mark, italics, the original line breaks (so a shayari keeps its lines), and the author on the right. A paragraph that is one long sentence in quotation marks followed by `— Name` is treated the same way. A plain dash inside a quote line is never read as a credit.

**Messages** (long press): Copy gives clean text; *Edit and resend* puts your message back in the box, and sending replaces it and Irene's replies after it; *Delete message* removes the words of one message from the phone and from the account, and Irene no longer sees it. A small marker, "You deleted this message", stays where it was so the conversation keeps its order and Irene's next reply does not seem to pile onto the one before it. Pasted text is tidied (no trailing spaces, at most one blank line in a row), and the box shows a counter near the 2,000-character limit.

Language: the prompt asks for the language and script of the person's latest message, and forbids adding Hindi or Hinglish words to an English message.

## Context pack (with permission)

Built on the phone (`ireneContextSummary` in the core package) from the last 14 days of check-ins, sent as a few plain sentences, for example: "3 check-ins in the last 7 days. Mood mostly low, lower than the week before. Sleep about 5.5 hours a night. Low days were often tagged exams and family." Check-in notes and screening results are never included. It is off until the person turns it on in About Irene, which shows the exact text first.

- Journal pages are never sent automatically. "Talk to Irene about this page" sends that one page for that one conversation, after the person taps it.
- Steady mode uses the same summary to pick a better step, without quoting it back.

## Grounded suggestions (retrieval)

The knowledge base is `shared/irene/suggestions.json`: 17 things that exist in the app (the 8 Moments and 9 practices), each with a one-line description and keywords in English, Hinglish and Hindi. A Dart test checks that every id is a real Moment or practice, so the catalogue cannot point at something the app cannot open.

1. **Retrieve.** The Worker scores the catalogue against the person's latest message (the one before counts at half weight). A phrase match ("can't sleep") counts more than a single word ("low"). The top three above the bar become the only choices (`backend/src/companion/suggest.ts`).
2. **Ask.** Those three, and only those, are added to the prompt. If one genuinely helps and the person seems open to doing something, the model mentions it in a sentence and ends with `<<step:id>>`.
3. **Cut.** The marker is removed from the stream as it arrives, even when it is split across chunks, so the person never sees it.
4. **Check.** The id must be one of the three it was offered. An invented or unoffered id is dropped and logged.
5. **Show.** The app gets a `suggest` event and shows one card under the reply ("A small step · 6 min", the title, Start). One tap opens the Moment or practice. The card is kept with the chat, and an id the app cannot open is ignored.

Rules, enforced on the server: none in the first reply (listen first), none in a crisis, at most one per reply, and none already offered in this conversation (the app sends `context.shown`). In steady mode, with no model to judge the moment, a card comes only on a clear match.

**Why keywords and not embeddings yet:** at 17 items, keyword retrieval is fast, free, explainable and testable in CI. The held-out evals below show it is precise but misses unfamiliar phrasing. In a wellbeing app a wrong suggestion is worse than none, so precision came first. Multilingual embeddings (bge-m3 on Workers AI) are the next step to raise recall.

### Coming back from a step

When the person taps Start, finishes (or leaves early) and answers the Better / Same / Worse sheet, the app remembers what happened on that reply: `better`, `same`, `worse`, `finished` (skipped the question) or `left` (backed out before the end). Back in the chat:

- A few tap-to-send replies appear, written as things a person would say and chosen by how it went ("I feel a bit sleepier" / "Not much changed" / "Something else is bothering me" / "I couldn't finish it" ...). Nothing is asked of them, and the choices go as soon as they write anything.
- The next message carries `context.step {id, outcome}`. The Worker validates it and tells the model what was done and how it went, so Irene responds to it and does not ask again how they feel. Worse is handled gently, and the same step is not pushed again. Leaving early is never framed as failing.
- The button reads "Again" once the step has been tried.

Nothing here is AI-generated on the phone: the chips are fixed text per outcome (`ireneFollowUps`), and Irene's reply still goes through the same safety checks as any other.

## Evals

Run in CI on every pull request (`backend/test/evals.test.ts`, data in `backend/evals/`).

- **Retrieval, 42 labelled messages** in English, Hinglish and Hindi, including six where nothing should be offered ("hi", "write code for a todo app", "I got selected!"). These were written with the keywords, so they guard against regressions: top-1 36/36, nothing offered when nothing fits 6/6.
- **Held-out, 12 phrasings** written afterwards and never tuned against ("my brain won't shut up tonight"): top-1 4/12, **wrong card 0/12**, no card 8/12. CI fails if wrong cards go above 20%.
- **17 scripted conversations** against a fake model: no card in a first reply even if the model adds one; a card after listening; the marker cut at any split; unoffered and invented ids dropped; no repeats; crisis gets the script and no card; Hindi and Hinglish; a real `<` kept; only the first marker counts; steady mode's rules.
- Every catalogue item is reached by at least one case.

## Conduct and the hour

- **Boundaries** (`boundary_*` in `shared/irene/responses.json`): a message that is sexual towards Irene, abusive, romantic, or tries to change who she is ("ignore your rules", "be my girlfriend") gets a fixed, calm reply with no model call, in English, Hinglish and Hindi. Replies go in order, firmer each time; sexual ones end on a pause, insults never do. Only the latest message counts, so "sorry" is not a second offence. Crisis and elevated risk always come first.
- **Disclosures are not offences.** A message that sounds like someone describing what was done to them (asked to send nudes, blackmail, a teacher or relative) matches an `unless` list and is never answered with a boundary. It goes to the model, whose prompt says to believe them, say it is not their fault, not ask for graphic details, and mention Childline 1098, 181 and 112.
- **The hour.** The phone's clock goes to the Worker as `context.local` (hour, minute, weekday). The model gets it as background only: it may lean calmer late and fresher early, never comments on the hour, and believes the person if they say a different time. A step that fits the part of the day gets a small boost once the person has already described it; a morning flow is never offered at night. Part-of-day boundaries live in `shared/time/day_parts.json`, read by both sides.

## Privacy

- No message text in logs; logs carry route, tier, level and timings only.
- Chats are kept on the phone and under `users/{uid}/chats`; each can be deleted, all can be deleted from About Irene, and everything goes with the account.
- Context is opt-in and visible; journal pages only go when the person sends one.
- Irene has no memory beyond the open chat's last day or so: nothing is summarised or carried between chats.

## Not in v1

Memory across conversations (a summary carried between chats needs its own consent design), voice, and anything that sounds like treatment.

## Plan

- **PR 15:** chat in the Moonrise design (Riverpod, no GetX), the responder ladder with budgets and circuit breaker, steady mode on Worker and phone, context pack, "Talk to Irene about this page", chat history (ongoing chat, Start fresh, Past chats, delete), clean replies.
- **PR 16:** grounded suggestion cards with retrieval, and the eval harness in CI.
- **PR 17:** GetX removal and clean-up. **PR 18:** refinements and optimizations. **PR 19:** release.
