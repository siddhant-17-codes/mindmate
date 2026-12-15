# 0003. A Cloudflare Worker, only for the AI

**Status:** accepted

## Context
Calling a model provider from the phone would put the API key inside the APK, where
anyone can extract it. The AI also needs per-person limits.

## Decision
A small Worker (Hono, TypeScript) is the only server component. It verifies the
Firebase ID token, counts quotas in a Durable Object, runs the safety checks,
and streams the reply back as server-sent events.

## Why
- Keys stay on the server and can be rotated without an app update.
- A Durable Object gives exact per-user counts under concurrency, which a
  plain key-value store does not.
- Workers start fast and the free plan is enough for a portfolio-scale app.
- Token verification uses Google's public keys (`jose`), so the Firebase Admin
  SDK, which does not run on the edge runtime, is not needed.

## Given up
- A second language (TypeScript) next to Dart. Shared JSON contracts
  ([ADR 0006](0006-shared-json-contracts.md)) keep the two from drifting apart.
