# Testing

The aim: any change that could hurt a person (wrong safety call, wrong data
access, wrong signal) fails a test before it reaches a phone.

| Layer | Where | Tool | What it proves |
| --- | --- | --- | --- |
| Domain logic | `packages/mindmate_core/test` (22 files, 402 tests) | `dart test` | Scores, Early Signal, insights, safety rules, steady replies, export/erase, journal sync |
| App | `test/` (26 files, 238 tests) | `flutter test` | Screens, providers, routing, adaptive layout, splash timing, crash-report switch |
| Backend | `backend/test` (12 files, 51 tests) | `vitest` | Auth, quotas, safety pipeline, reply ladder, SSE format |
| Security rules | `firebase/` | Firestore emulator | Who can read or write what |
| Reference match | `shared/analytics` | Dart vs Python | The Dart Early Signal engine equals the research reference |
| Reply quality | `shared/irene/cases.json` | Dart and TS | 141 labelled messages hit the right steady reply, on both sides |
| Safety phrases | `shared/safety/cases.json` | Dart and TS | Crisis, elevated, negated and idiom cases agree on both sides |

## How the test pyramid is shaped
- **Most logic is pure Dart**, so most tests are fast and have nothing to mock.
- **Every external dependency is injected** (clock, stores, API, Firebase), so
  screen tests run offline in milliseconds.
- **Time is a parameter**, not `DateTime.now()`. Day boundaries, drift windows
  and "good evening" are tested at exact instants.
- **Contracts are tested twice**: the same JSON cases run against Dart and
  TypeScript.

## What CI runs on every pull request
1. Backend: type-check, tests, bundle check.
2. Firestore rules: emulator tests.
3. Dart engine: `dart analyze --fatal-infos`, tests, `dart format` check.
4. App: lock-file check, `flutter analyze`, tests, release build, APK size budget (80 MB).
5. Security: CodeQL and a full-history secret scan.

A pull request cannot merge until the four required checks pass.

## Run it yourself
```bash
# domain logic
cd packages/mindmate_core && dart test

# app
flutter test

# backend
cd backend && npm ci && npm test

# security rules (needs Java for the emulator)
cd firebase && npm ci && npm test
```

## Not tested (honestly)
- Real-device behaviour on tablets and foldables (layout is tested at seven
  window sizes, but not on hardware).
- Live model-provider behaviour (hosted and edge models); tests use fakes.
- Accessibility with a screen reader beyond semantic labels on key controls.
