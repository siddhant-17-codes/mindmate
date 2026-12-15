<div align="center">

<img src="site/assets/icon.png" alt="MindMate" width="96" height="96">

# MindMate

**A calm place for your mind.**<br>
A Flutter mental-health companion for young people in India. It notices when
you are slipping, before you do, and helps you take the next small step.

[Download for Android](https://siddhant-17-codes.github.io/mindmate/) ·
[Architecture](docs/ARCHITECTURE.md) ·
[Security](docs/SECURITY.md) ·
[Changelog](CHANGELOG.md)

[![CI](https://github.com/siddhant-17-codes/mindmate/actions/workflows/ci.yml/badge.svg)](https://github.com/siddhant-17-codes/mindmate/actions/workflows/ci.yml)
[![Security](https://github.com/siddhant-17-codes/mindmate/actions/workflows/security.yml/badge.svg)](https://github.com/siddhant-17-codes/mindmate/actions/workflows/security.yml)
[![Uptime](https://github.com/siddhant-17-codes/mindmate/actions/workflows/uptime.yml/badge.svg)](https://github.com/siddhant-17-codes/mindmate/actions/workflows/uptime.yml)
[![Latest release](https://img.shields.io/github/v/release/siddhant-17-codes/mindmate)](https://github.com/siddhant-17-codes/mindmate/releases/latest)

<img src="docs/assets/hero.png" alt="MindMate screens: Today, Early Signal, Irene, Pattern, Practices">

</div>

> **MindMate is a portfolio project, not a medical device.** It does not
> diagnose or treat anything. In a crisis in India, call Tele-MANAS on **14416**
> (free, 24 hours) or **112**.

## What it does

| | |
| --- | --- |
| **Check in, 15 seconds** | Mood, energy, sleep and an optional note. Every answer is used straight away. |
| **Early Signal** | Compares the last week with *your own* last four weeks and gently says so when you drift, drop or go quiet, always with the numbers behind it. |
| **Irene, an AI companion** | Talks in English, Hindi or Hinglish. A reply always comes: Gemini, then a second model, then a no-model "steady mode" that also works offline. A crisis message never reaches a model. |
| **Pattern** | Thirty days of your own check-ins: typical mood, sleep, what you tag most. |
| **Practices** | Guided, a few minutes each, with music: can't sleep, mind racing, panic rising, and more. Remembers what helped you. |
| **Mood and worry checks** | PHQ-9 and GAD-7, explained in plain words, never presented as a diagnosis. |
| **Circle and safety plan** | Up to five people to reach in a hard moment, and a plan you write when you are well. |
| **Yours to take or erase** | Export or delete everything from the Me tab. |

<details>
<summary><b>More screens</b></summary>
<br>
<p>
<img src="docs/assets/screenshots/01-welcome.png" width="19%">
<img src="docs/assets/screenshots/04-checkin.png" width="19%">
<img src="docs/assets/screenshots/07-screening.png" width="19%">
<img src="docs/assets/screenshots/08-irene.png" width="19%">
<img src="docs/assets/screenshots/10-irene-crisis-help.png" width="19%">
</p>
<p>
<img src="docs/assets/screenshots/11-today-day-theme.png" width="19%">
<img src="docs/assets/screenshots/12-practices-day-theme.png" width="19%">
</p>
Night is the default theme; Day is one tap away. The layout adapts from small
phones to tablets and wide windows.
</details>

## Install

Open **[siddhant-17-codes.github.io/mindmate](https://siddhant-17-codes.github.io/mindmate/)**
on your Android phone, or read the [install guide](docs/INSTALL.md) (it
explains the two Android prompts you will see and how to verify the file).
Every release is built by CI from a tag on `main`, signed with one key, and
published with checksums and a build attestation.

## How it works

```mermaid
flowchart LR
  A["Flutter app<br/>Riverpod · go_router"] --- C["mindmate_core<br/>pure Dart"]
  A -- "sign in" --> F1["Firebase Auth"]
  A -- "owner-only rules" --> F2[("Firestore")]
  A -- "HTTPS + ID token · SSE" --> W["Cloudflare Worker<br/>quotas · safety · reply ladder"]
  W --> G["Gemini"]
  W --> L["Workers AI<br/>Llama Guard 3 · Llama 3.1"]
```

Three ideas carry the design:

1. **Logic lives outside the UI.** Scores, Early Signal, safety rules and
   steady replies are pure Dart in `packages/mindmate_core`, tested with no
   Flutter and no network.
2. **A reply always comes.** Irene falls through a ladder of providers down to
   a no-model responder that runs on the phone. Crisis messages are handled by
   fixed, reviewed text and never sent to a model.
3. **Data is isolated by rules, not by hope.** Everything personal lives under
   `users/{uid}`; Firestore rules (tested against the emulator in CI) allow
   only that user to touch it.

Read the whole story, with sequence diagrams for sign-in, check-in, Early
Signal and the Irene pipeline, in **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)**.
The reasons behind each choice are in **[docs/adr](docs/adr/README.md)**.

## Tech stack

| Area | Choice |
| --- | --- |
| App | Flutter 3.29, Dart 3.7, Riverpod, go_router, Material 3 with a custom Night/Day design system |
| Data | Firebase Auth, Cloud Firestore, Crashlytics (Spark plan) |
| Backend | Cloudflare Worker (Hono, TypeScript), Durable Object with SQLite for quotas |
| AI | Gemini (model chain), Workers AI (Llama 3.1 8B, Llama Guard 3), a hand-written steady-mode bank |
| Quality | 690+ automated tests, CodeQL, secret scan on full history, Dependabot, APK size budget |
| Release | GitHub Actions: signed split APKs, SHA-256 sums, build provenance, in-app update check |

## Repository map

```
lib/                      the app (features, services, design system)
packages/mindmate_core/   pure Dart domain logic            (402 tests)
test/                     app tests                         (238 tests)
backend/                  Cloudflare Worker                 (51 tests)
firebase/                 Firestore rules + emulator tests
shared/                   JSON used by both Dart and TypeScript
tools/                    reference simulator, asset generators
docs/                     architecture, ADRs, security, privacy, testing, releasing
site/                     the download page (GitHub Pages)
.github/workflows/        CI, security, uptime, release, pages
```

## Run it

You need Flutter 3.29 (Dart 3.7), the Android SDK, and JDK 17 or 21 with
`JAVA_HOME` pointing at the JDK folder itself (for example
`C:\Program Files\Java\jdk-21`, not its `bin` folder).

```bash
flutter pub get
flutter run                # debug, on a connected phone or emulator
flutter run --profile      # use this to judge speed
```

The app talks to the deployed backend by default. To use your own:

```bash
flutter run --dart-define=MINDMATE_API=https://your-worker.example.workers.dev
```

The Firebase client configuration is committed on purpose. It identifies the
app and is shipped in every APK; data access is controlled by the security
rules. See [docs/SECURITY.md](docs/SECURITY.md#about-the-firebase-api-key-in-the-repository).
To run against your own Firebase project, replace those two files and deploy
`firebase/firestore.rules`.

## Test

```bash
flutter analyze && flutter test                  # app
cd packages/mindmate_core && dart test           # domain logic
cd backend && npm ci && npm test                 # Worker
cd firebase && npm ci && npm run test:emulator   # rules (needs Java)
```

More in [docs/TESTING.md](docs/TESTING.md). Releasing is in
[docs/RELEASING.md](docs/RELEASING.md).

## Honest limits

- The steady-mode replies and Hindi wording were written by the author and have
  **not** been reviewed by a clinician. Counsellor review is planned.
- Early Signal's thresholds were tuned on simulated people, not clinical data.
- Free AI tiers can run out; that is exactly what the reply ladder is for.
- Android only for now. iOS needs a paid Apple developer account.
- Tested on phones; tablet layouts are verified by automated tests at several
  sizes, not on hardware.

## Documentation

| | |
| --- | --- |
| [Architecture](docs/ARCHITECTURE.md) | Layers, data model, sequence diagrams, offline behaviour, pipeline |
| [Decision records](docs/adr/README.md) | Why each major choice was made, and what it cost |
| [Irene in depth](docs/IRENE.md) | The companion's safety pipeline, reply ladder and steady bank |
| [Product plan](docs/PRODUCT.md) | Who it is for, principles, what it will not do |
| [Security](docs/SECURITY.md) · [policy](SECURITY.md) | Threat model and how to report a problem |
| [Privacy](docs/PRIVACY.md) | What is stored, where, and who can see it |
| [Testing](docs/TESTING.md) · [Releasing](docs/RELEASING.md) | How quality is kept and how a release is made |
| [Install guide](docs/INSTALL.md) | Getting the app on a phone, verifying the file |
| [Audits](docs/audits/AUDIT-2.md) | Self-audits and what was fixed |
| [Backend](backend/README.md) | Endpoints, safety pipeline, deployment |

## About

Built by **Siddhant Thakur** as an MCA major project and then taken to
production quality as a portfolio project. Feedback:
[mindmateappsupport@gmail.com](mailto:mindmateappsupport@gmail.com).
[LinkedIn](https://www.linkedin.com/in/siddhantthakur-/) ·
[GitHub](https://github.com/siddhant-17-codes)

All rights reserved for now; the source is public so it can be read and
reviewed. A licence will be added before any reuse is invited.
