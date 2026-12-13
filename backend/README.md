# MindMate API (Cloudflare Worker)

Small edge backend for the MindMate app. It holds every secret the app must
not ship, verifies who is calling, enforces per-user quotas, and runs the
AI parts behind a safety pipeline.

```
app ──(Firebase ID token)──▶ Worker ──▶ Gemini (companion, fallback chain)
                               │──────▶ Workers AI: Llama 3.1 8B (second rung), Llama Guard 3 (safety)
                               │──────▶ Steady mode: shared/irene/responses.json (no model)
                               └──────▶ Durable Object per user (quotas, SQLite)
```

## Endpoints

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/health` | none | Status and version |
| POST | `/v1/safety/check` | Firebase ID token | `{ "text" }` → `{ level, layers, matches, help }` |
| POST | `/v1/chat` | Firebase ID token | Companion reply as server-sent events |

Errors are always `{ "error": { "code", "message", ... } }`. Codes:
`unauthenticated` (401), `invalid_input` (400), `too_large` (413),
`quota_exceeded` (429, with `retry-after` and `resetsAt`), `not_found`,
`internal`.

### `/v1/chat`

Request:

```json
{
  "messages": [{ "role": "user", "text": "rough day at college" }],
  "context": { "summary": "mood below usual 5 of last 7 days; sleep about 5h" }
}
```

`messages` holds up to the last 20 turns; the last must be from the user.
`context` is optional and only sent when the user allows the companion to see
their check-ins.

Response events, in order:

| Event | Data | Meaning |
|---|---|---|
| `risk` | `{ level, layers, help }` | Safety verdict for the user's message. `help` is Tele-MANAS when level is not `none` |
| `model` | `{ name }` | Which rung answered: a model name, `steady`, or `safety-script` for crisis |
| `delta` | `{ text }` | Next piece of the reply |
| `retract` | `{ text, categories }` | The finished reply failed the safety check: replace it with `text` |
| `retract` | | Also sent when a model reply broke off mid-sentence; `text` is a whole steady reply |
| `done` | `{ level }` | End of reply |

## Safety pipeline

1. **Rules** (`src/safety/rules.ts`): phrase list in English, Hindi and
   Hinglish from `shared/safety/phrases.json`, the same file the app uses.
   Idioms are removed first; a negation lowers crisis to elevated, never to
   none.
2. **Classifier** (`src/safety/classifier.ts`): Llama Guard 3 on Workers AI.
   Self-harm (S11) means crisis. If the model is unreachable, the rules still
   decide.
3. **Reply check**: the finished companion reply is classified; any unsafe
   category triggers `retract`.

A message assessed as crisis never reaches the language model: the user gets
a fixed, reviewed reply with Tele-MANAS (14416), and the app shows its crisis
card.

## Development

```bash
npm ci
npm test          # vitest: auth, quotas, safety, streaming, fallback
npm run typecheck
cp .dev.vars.example .dev.vars   # add a Gemini key for local runs
npm run dev
```

All external services are injected (`src/app.ts` takes `Deps`), so tests use
fakes and never call Google or Cloudflare.

## Deploying (free plan)

1. `npx wrangler login`
2. `npx wrangler secret put GEMINI_API_KEY` (key from Google AI Studio)
3. Check `GEMINI_MODELS` in `wrangler.toml` against the models AI Studio
   lists for the key.
4. `npm run deploy`

Limits per user per day are set in `wrangler.toml` and reset at midnight UTC.
`/v1/chat` never answers with an error for quotas: see the reply ladder in
`docs/IRENE.md`. `DAILY_SAFETY_LIMIT` still applies to `/v1/safety/check`.
