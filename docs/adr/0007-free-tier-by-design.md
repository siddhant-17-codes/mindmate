# 0007. Everything runs on free tiers, by design

**Status:** accepted

## Context
MindMate is a portfolio project. It should stay online for years at no cost,
and must never produce a surprise bill.

## Decision
Firebase Spark, Cloudflare free plan, GitHub free, and free AI tiers. No
billing account is attached where the platform allows that.

## Consequences that shaped the design
- Per-user and global quotas, with a circuit breaker, so no one can burn the
  shared allowance.
- Small payloads, local-first writing, and early signals computed on the phone.
- The reply ladder ([ADR 0004](0004-reply-ladder-and-steady-mode.md)) exists
  partly because free AI quotas are not guaranteed.
- No Play Store listing yet (a one-time fee and a 14-day closed test).

## Revisit when
There are real users. Then: paid AI tier with budget alarms, and a Play listing.
