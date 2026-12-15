# 0006. Safety and reply rules are shared JSON, not duplicated code

**Status:** accepted

## Context
The phone (Dart) and the Worker (TypeScript) must apply the same crisis phrases
and give the same steady replies. Two copies maintained by hand will drift.

## Decision
The phrase lists, reply bank and test cases live as JSON in `shared/`. Both
sides load the same files and are tested against the same labelled cases.

## Why
- One edit changes both sides.
- A phrase that works on one side but not the other fails CI.
- Non-programmers (a reviewing counsellor) can read and edit JSON.

## Given up
- Needs a tiny loader on each side and a build step that bundles the JSON.
