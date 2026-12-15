# 0004. A reply ladder with a no-model "steady mode"

**Status:** accepted

## Context
MindMate's companion talks to people who may be low or in distress. Free AI
tiers run out, fail, or are slow. "Sorry, try again later" is a bad answer to
someone who just opened up.

## Decision
Replies come from a ladder, best first: a hosted LLM, then an open model on the
edge (Llama 3.1 on Workers AI), then **steady mode** on the Worker, then **steady mode on the phone**. Steady
mode is a hand-written responder with no model: 104 situations, 650 replies in
English, Hindi and Hinglish, chosen by phrase scoring. Before any of this, a
safety gate runs on the phone and the server, and a crisis message never
reaches a model.

## Why
- **A reply always comes**, even with no network.
- Crisis handling is deterministic and reviewable. A fixed reply plus the
  Tele-MANAS number (14416) is safer than a generated one.
- Measurable: steady mode is scored against 141 labelled messages in CI.
- Each tier has its own daily budget per person and a circuit breaker for
  project-wide quota exhaustion, so one provider failing does not slow every
  message.

## Given up
- Steady replies are less flexible than a model's. They are written to be
  warm and plain, not clever.
- Steady replies are written by the owner, not by a clinician. The docs say so,
  and counsellor review is on the roadmap.
