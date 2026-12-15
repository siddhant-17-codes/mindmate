# 0005. Early Signal runs on the phone and compares you with yourself

**Status:** accepted

## Context
A useful nudge ("your last week looks lower than your usual") must not feel like
a diagnosis, must be explainable, and must work on very little data.

## Decision
- Pure Dart, deterministic, on the phone. No model, no server call.
- Each person is compared with their **own** 28-day baseline, not a population.
- Every signal carries its reason and the numbers behind it.
- Guards against false alarms: minimum data, a spread floor, confirmation days
  and a cooldown.
- Prototyped and back-tested in Python (`tools/early_signal_sim/`), then ported
  to Dart. Shared fixtures in `shared/analytics/` make both fail if they diverge.

## Why
- Privacy: check-ins never leave the person's own account to compute a signal.
- Explainability: "4 of the last 7 days below your usual" can be shown and
  challenged; a model score cannot.
- Testability: same inputs, same output, and the persona simulations act as
  regression tests for the thresholds.

## Given up
- It cannot learn from other people. Thresholds were tuned on simulated
  personas, not on real clinical data, and the app does not claim otherwise.
