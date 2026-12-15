# 0010. Suggestions: retrieve first, let the model point, validate after

**Status:** accepted

## Context
Irene should offer one small, real step ("a 6-minute wind-down") when it helps.
A model asked to suggest things will invent features, repeat itself, or offer
steps in the middle of a crisis.

## Decision
1. **Retrieve.** The Worker scores a catalogue of the 17 real steps in the app
   (`shared/irene/suggestions.json`, keywords in English, Hinglish and Hindi)
   against the latest message and keeps the top three above a bar.
2. **Ask.** Only those three are put in the prompt. If one helps, the model ends
   its reply with `<<step:id>>`.
3. **Cut.** A stream filter removes the marker as it arrives, even when it is
   split across chunks.
4. **Validate.** The id must be one of the three offered; anything else is
   dropped and logged.
5. **Show.** The app receives one `suggest` event and shows one card.

Rules enforced on the server: none in a first reply, none in a crisis, at most
one per reply, never one already shown.

## Why
- The model can only ever point at something real and relevant.
- Retrieval is fast, free, explainable and testable in CI.
- Keywords before embeddings, because with 17 items precision matters more than
  recall: a wrong suggestion is worse than none. The held-out set shows wrong
  cards at 0 of 12 (top-1 4 of 12), and CI fails if wrong cards exceed 20%.

## Given up
- Recall on unfamiliar phrasing. The documented next step is multilingual
  embeddings, measured on the same held-out set.
