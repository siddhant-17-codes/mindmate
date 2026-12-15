# 0002. The app talks to Firestore directly; security rules are the API

**Status:** accepted

## Context
Personal data (check-ins, journal, screenings) needs to be saved, synced and
protected. A classic design puts a server API in front of a database.

## Decision
The app reads and writes Firestore directly. Every document lives under
`users/{uid}`, and `firestore.rules` allows only that signed-in user to touch it.
Rules also validate field types, ranges and sizes.

## Why
- Less to build, host, patch and attack: no CRUD server on the free plan.
- Offline persistence and live streams come with the client library.
- The rules are small enough to test completely: a Node test suite runs them
  against the Firestore emulator in CI (own data allowed; other users, signed-out
  callers, oversize or malformed documents denied; screenings and chat messages
  cannot be edited after the fact).

## Given up
- Anything that needs to look across users (leaderboards, matching) cannot be
  done safely this way. MindMate has no such feature on purpose.
- Rules are not code you can step through; mistakes are found by tests, not a
  debugger. This is why the rules have their own CI job.

## Revisit when
A feature needs server-side logic or cross-user reads. Add a thin API for that
feature only.
