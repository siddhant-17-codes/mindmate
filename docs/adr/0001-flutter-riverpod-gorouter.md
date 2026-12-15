# 0001. Flutter, Riverpod and go_router

**Status:** accepted

## Context
One developer, Android first, a possible iOS release later, and a design that
is custom (moon, sky, night and day themes) rather than stock Material.

## Decision
- **Flutter** for the app: one codebase, full control over drawing.
- **Riverpod** for state: every store, stream and service is a provider.
- **go_router** for navigation, with one `AuthController` deciding sign-in routes.

## Why
- Riverpod providers can be replaced in a test with one line, so screens are
  tested without Firebase. This is what makes 238 app tests run offline.
- Providers are declared at top level and compiled, so a missing dependency is
  caught early rather than at a button press.
- A single router plus a single place that reacts to sign-in changes removes a
  whole class of bugs where two screens navigate at once.

## Given up
- Native Android UI conventions come from Flutter's emulation, not the platform.
- Riverpod has a learning curve and some boilerplate compared with
  `setState`. For a small number of screens that would have been faster to
  write, but not to test.
