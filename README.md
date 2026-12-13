# MindMate

MindMate is a mental-health companion app for young people in India, built
with Flutter for Android. A signed-in user can:

- chat with an AI companion (Gemini, behind our own backend) that has a
  fixed crisis response pointing to Tele-MANAS (14416)
- answer mood surveys and night check-ins, and take the PHQ-9 and GAD-7 screenings
- use "Balance" tools: breathing, yoga, self-care, journaling and meditation
  (a sound library of owned or public-domain audio is planned)
- keep a daily priority task and a task list
- export or delete all their data from the profile page

It is not a medical device and does not diagnose anything.

The plan for the next version (Irene the companion, screenings, Early
Signal, practice library) is in [`docs/PRODUCT.md`](docs/PRODUCT.md).

> Status: work in progress. The audit in
> [`docs/audits/AUDIT-1.md`](docs/audits/AUDIT-1.md) lists the known problems
> (app size, sign-up verification gap, release signing) before the planned
> redesign.

## How it fits together

```
Flutter app (lib/, Riverpod)                packages/mindmate_core (pure Dart)
  ├─ Firebase Auth (email + Google)        screening scores, Early Signal,
  ├─ Cloud Firestore (users/{uid}/...)     safety phrase rules, SSE parsing,
  └─ HTTPS + SSE ──► backend/ (Cloudflare  export/erase engine (unit tested)
                        Worker, Hono)
                        ├─ verifies the Firebase ID token
                        ├─ per-user daily quota (Durable Object)
                        ├─ safety: phrase rules + Llama Guard (Workers AI)
                        └─ Gemini streaming, with a model fallback chain
```

- `lib/` – the app. Routes are in `lib/constants/routes.dart`; the first
  screen is a splash page, and `AuthController` decides where a user goes
  after every sign-in or sign-out.
- `packages/mindmate_core/` – logic with no Flutter or network, shared by
  the app and its tests.
- `shared/safety/phrases.json` – the crisis phrase list, one copy used by
  both the app (on-device check, works offline) and the backend.
  `shared/safety/cases.json` holds test cases both sides must agree on.
- `backend/` – the Worker API. See [`backend/README.md`](backend/README.md)
  for endpoints, the safety pipeline and deployment.
- `firebase/` – Firestore security rules and their emulator tests.
- `tools/early_signal_sim/` – Python reference for the Early Signal
  detector, used to generate test fixtures.

All personal data lives under `users/{uid}` in Firestore and only that
user can read or write it (`firebase/firestore.rules`).

## Run the app

You need Flutter 3.29 (Dart 3.7), the Android SDK, and JDK 17 or 21 with
`JAVA_HOME` pointing at the JDK folder itself (for example
`C:\Program Files\Java\jdk-21`, not its `bin` folder).

```
flutter pub get
flutter run                # debug, on a connected phone or emulator
flutter run --profile      # use this to judge speed; debug is much slower
```

The app talks to the deployed backend by default. To use another one:

```
flutter run --dart-define=MINDMATE_API=https://your-worker.example.workers.dev
```

The Firebase project config (`android/app/google-services.json`,
`lib/firebase_options.dart`) is committed; these are client identifiers,
not secrets, but their API keys should be restricted in Google Cloud.

Third-party music and podcast episodes used to be bundled in the app
(567 MiB). They were removed because their licences did not allow
redistribution; the app no longer ships any audio.

## Test

```
flutter analyze
flutter test                                  # app tests (no Firebase needed)

cd packages/mindmate_core
dart analyze --fatal-infos && dart test       # domain logic
dart format lib test                          # CI fails on unformatted code

cd backend && npm ci && npm test              # Worker (vitest, fakes only)

cd firebase && npm ci && npm run test:emulator   # rules, needs Java
```

CI (`.github/workflows/ci.yml`) runs all of the above and builds a debug
APK on every pull request.
