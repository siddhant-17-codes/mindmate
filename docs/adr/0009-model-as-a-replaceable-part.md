# 0009. The language model is a replaceable part

**Status:** accepted

## Context
Free AI tiers change their limits, models, names and terms often. A companion
that is welded to one provider is down when that provider is, and its quality
depends on someone else's roadmap.

## Decision
Put everything that matters *around* the model, and make the model a part with
one small interface:

```ts
interface CompanionModel {
  stream(system: string, turns: ChatTurn[], signal?: AbortSignal): AsyncGenerator<StreamChunk>;
}
```

The reply ladder is a list of `Tier { name, model, perUserDaily }`. Safety,
quotas, the circuit breaker, the suggestion protocol and the reply check do not
know which model is behind a tier.

## Why
- **Resilience:** a tier that is out of quota, failing or retired is skipped,
  and the next one answers.
- **Testability:** tests use a fake model that can emit any text, including
  malformed markers and unsafe replies.
- **Honesty about cost:** each tier has its own per-person budget, so one
  provider's allowance cannot be burned by one person.
- **Focus:** the interesting engineering is the safety, retrieval, validation
  and measurement, and that survives a change of provider.

## Given up
- A little indirection, and prompts that must work acceptably on more than one
  model. Steady mode, which needs no model at all, is the final backstop.
