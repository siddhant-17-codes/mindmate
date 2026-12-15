# How AI is used in MindMate

A short, honest map: where AI is used, where it is deliberately **not** used,
how it is kept under control, and how AI helped build the project.

## 1. The stance

AI is a component, not the architecture. Anywhere a wrong answer could hurt
someone, MindMate uses deterministic, testable code. AI is used where its
strength (fluent, warm, flexible language) is what the person needs, and it is
wrapped in checks on both sides.

## 2. Where AI is used

| Place | What the AI does | What surrounds it |
| --- | --- | --- |
| **Irene's replies** (tiers 1 and 2 of the ladder) | Writes a short, warm reply in the person's language and script | Safety gate before it, reply check after it, fixed prompt contract, per-person budgets, circuit breaker, stream filter, step validation |
| **Safety classification** (server) | An open safety classifier (Llama Guard 3) reads the user's text, and again the finished reply | It is a *second* layer after deterministic phrase rules, never the only one |

## 3. Where AI is deliberately not used

This is as much a design decision as where it is used.

| Place | What is used instead | Why |
| --- | --- | --- |
| **Crisis detection and the crisis reply** | Phrase rules (English, Hindi, Hinglish), fixed reviewed text, Tele-MANAS 14416 | Reviewable, testable, and never subject to a model's mood. A crisis message is never sent to a model. |
| **Early Signal** (noticing a slide in mood) | Median and MAD statistics, an EWMA, explicit thresholds | Must be explainable ("7 of your last 7 days"), reproducible and testable against a reference. |
| **Screenings (PHQ-9, GAD-7)** | Standard published scoring and bands | Validated instruments, not home-made scores. |
| **The last-resort reply (steady mode)** | 650 hand-written replies chosen by a scorer | So a reply exists with no model and no network. |
| **Boundaries** (abuse, sexual messages, "ignore your rules") | Fixed calm, escalating replies | Not worth a model's improvisation. |
| **Which in-app step to suggest** | Keyword retrieval over a real catalogue, then validation | A model must not invent a feature the app does not have. |

## 4. Controls around the model

1. **Fixed prompt contract.** Plain text, the person's language, short replies,
   at most one question, never a diagnosis, believe a disclosure. Behaviour that
   must never depend on the model (crisis handling) is done in code, not in the
   prompt.
2. **Minimal, opt-in context.** The model sees a few plain sentences about the
   last 14 days only if the person allowed it. Free-text notes and journal pages
   are never included; a journal page goes only when the person sends that one
   page.
3. **Constrained actions.** The model may point at one of at most three real
   steps; the server validates the id and drops anything else.
4. **Output checks.** The finished reply is classified again; unsafe or cut-off
   replies are retracted and replaced with a whole steady reply.
5. **Budgets, not walls.** Per-person daily budgets per tier and a circuit
   breaker for project-wide quota; past a budget the person is moved to the next
   rung, never cut off.
6. **Observability without content.** Logs record route, tier, skip reasons,
   risk level and timings, never text.
7. **Evaluated, not assumed.** Labelled sets (141 steady cases, 42 retrieval
   cases, a 12-phrasing held-out set, 17 scripted conversations) run in CI, with
   a hard gate on wrong suggestions.

## 4b. Provider-independence

Responders implement one streaming interface and sit in a configurable list.
Providers can be swapped, reordered or removed without touching safety, quotas,
suggestions or the reply check. See [ADR 0009](adr/0009-model-as-a-replaceable-part.md).

## 5. How AI helped build MindMate

MindMate was built with an AI coding assistant under my direction. The
working rules were:

- **I decide and own the design.** The product plan, the architecture and the
  decision records are mine; the assistant implemented, researched and
  reviewed against them.
- **Everything goes through a pull request.** Nothing reaches `main` without
  four passing checks (tests, rules, analysis, build) and my explicit merge.
- **Claims must be verified.** Two written audits of the code
  ([`audits/`](audits/)) separate what was *verified* (seen in code, a test or
  a phone run) from what was only *suspected*.
- **Secrets stay with me.** Signing keys and passwords are entered only by me,
  and never appear in the repository.

What this means in practice: the assistant is a fast, tireless pair of hands,
while decisions about safety, privacy and what the product will not do stay
with a person.

## 6. Limits

- Model behaviour is not fully predictable. That is why the checks are around
  it, not inside it.
- Steady-mode replies and Hindi wording are written by me and have not been
  clinician-reviewed.
- Free model tiers change. The ladder exists so a change degrades quality, not
  availability.
