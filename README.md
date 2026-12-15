<div align="center">

<img src="site/assets/icon.png" alt="MindMate" width="96" height="96">

# MindMate

**A calm place for your mind.**<br>
A Flutter mental-health companion for young people in India. It notices when
you are slipping, before you do, and helps you take the next small step.

[Download for Android](https://siddhant-17-codes.github.io/mindmate/) ·
[Architecture](docs/ARCHITECTURE.md) ·
[Early Signal deep dive](docs/EARLY_SIGNAL.md) ·
[Security](docs/SECURITY.md) ·
[Changelog](CHANGELOG.md)

[![CI](https://github.com/siddhant-17-codes/mindmate/actions/workflows/ci.yml/badge.svg)](https://github.com/siddhant-17-codes/mindmate/actions/workflows/ci.yml)
[![Security](https://github.com/siddhant-17-codes/mindmate/actions/workflows/security.yml/badge.svg)](https://github.com/siddhant-17-codes/mindmate/actions/workflows/security.yml)
[![Uptime](https://github.com/siddhant-17-codes/mindmate/actions/workflows/uptime.yml/badge.svg)](https://github.com/siddhant-17-codes/mindmate/actions/workflows/uptime.yml)
[![Latest release](https://img.shields.io/github/v/release/siddhant-17-codes/mindmate)](https://github.com/siddhant-17-codes/mindmate/releases/latest)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
![Flutter 3.29](https://img.shields.io/badge/Flutter-3.29-02569B?logo=flutter&logoColor=white)
![Dart 3.7](https://img.shields.io/badge/Dart-3.7-0175C2?logo=dart&logoColor=white)
![Cloudflare Workers](https://img.shields.io/badge/Cloudflare-Workers-F38020?logo=cloudflare&logoColor=white)

<img src="docs/assets/hero.webp" alt="MindMate on three phones: Early Signal on Today, a chat with Irene that offers a small step, and Today in the Day theme">

</div>

Built by **Siddhant Thakur** · [GitHub](https://github.com/siddhant-17-codes) · [LinkedIn](https://www.linkedin.com/in/siddhantthakur-/)

> **MindMate is a portfolio project, not a medical device.** It does not
> diagnose or treat anything. In a crisis in India, call Tele-MANAS on **14416**
> (free, 24 hours) or **112**.

**At a glance:** an Android app with a deliberately small backend · **Early
Signal** compares the last week with *your own* last four weeks (robust median
and MAD statistics, every signal explained with its numbers) · **Irene**, an
AI companion built like a safety-critical service, where *the model writes and
code decides*: a reply always comes (a hosted model, an open model on the edge,
then a no-model "steady mode" that works offline), a crisis message never
reaches a model, and a suggested step can only ever be something real · English, Hindi and Hinglish · Firestore rules that isolate every
person's data, tested against the emulator in CI · signed releases built only
by CI, with checksums and build provenance · runs entirely on free tiers · 690+
automated tests (402 domain, 238 app, 51 backend, plus the security rules) ·
an arm64 release APK of about 72 MB, down from a 603.6 MiB build.

**Contents:** [Problem](#the-problem) · [What it does](#what-it-does) · [Screens](#screens) ·
[Irene](#irene-the-heart-of-mindmate) · [Install](#install) · [Architecture](#architecture) · [Stack](#tech-stack) ·
[Reading the code](#how-to-read-this-codebase) ·
[Algorithms](#algorithms-and-techniques) ·
[Engineering decisions](#engineering-decisions) · [Run it](#run-it) ·
[Status and limits](#status-and-limits) · [Roadmap](#roadmap) ·
[Documentation](#documentation)

---

## The problem

Most young people who are stressed, low or anxious never see a counsellor.
Help usually comes late, after weeks of feeling worse. And the slide is
gradual: every day feels "a bit off", so nobody notices the slope, least of
all the person living it.

Two obvious answers both fail. A mood tracker that only draws a chart leaves
the person to interpret it. A chatbot that answers anything is dangerous when
the person is in crisis, and useless when its free quota runs out in the
middle of a conversation.

MindMate does three things differently:

1. **Every question gives something back.** A 15-second check-in is saved and
   used at once: a pattern, a suggestion or a gentle warning. Questions whose
   answers go nowhere do not exist.
2. **It compares you with yourself, and explains.** Early Signal says "lower
   than *your* usual, on 7 of your last 7 days", never "you are depressed".
3. **A reply always comes, and safety comes first.** A message that sounds like
   a crisis gets a fixed, reviewed reply and the Tele-MANAS number. It never
   reaches a language model. For everything else, Irene falls through a ladder
   of providers down to a responder that runs on the phone with no network.

It started as an MCA team project, where I led development. In December 2026 I
audited it (two written audits are in [`docs/audits`](docs/audits/)), rebuilt
it on a new architecture, and took it to production quality on my own. What
that involved is under [Engineering decisions](#engineering-decisions).

## What it does

| | |
| --- | --- |
| **Check in, 15 seconds** | Mood, energy, sleep and an optional note. Every answer is used straight away. |
| **Early Signal** | Notices a drift, a sudden drop, a run of missed days or a rising questionnaire score, always with the numbers behind it. |
| **Irene, an AI companion** | English, Hindi or Hinglish. A reply always comes; crisis messages are never sent to a model; she says clearly she is an AI, not a person. |
| **Pattern** | Thirty days of your own check-ins: typical mood, sleep, what you tag most. |
| **Practices** | Guided, a few minutes each, with original music: can't sleep, mind racing, panic rising, and more. Remembers what helped you. |
| **Mood and worry checks** | PHQ-9 and GAD-7, explained in plain words, never presented as a diagnosis. |
| **Write it down** | A private journal that is saved on the phone first and backed up after. |
| **Circle and safety plan** | Up to five people to reach in a hard moment, and a plan you write when you are well. |
| **Yours to take or erase** | Export or delete everything from the Me tab. |

## Screens

Every screen is rendered from the real app code in CI with sample data, so
nothing here is a mock-up. The chats are scripted examples.

**Night** (the default)

<p align="center">
<img src="docs/assets/screenshots/welcome-night.webp" width="16%" alt="Welcome">
<img src="docs/assets/screenshots/today-night.webp" width="16%" alt="Today">
<img src="docs/assets/screenshots/signal-night.webp" width="16%" alt="Early Signal">
<img src="docs/assets/screenshots/checkin-night.webp" width="16%" alt="Check-in">
<img src="docs/assets/screenshots/pattern-night.webp" width="16%" alt="Pattern">
<img src="docs/assets/screenshots/practices-night.webp" width="16%" alt="Practices">
</p>
<p align="center">
<img src="docs/assets/screenshots/irenestart-night.webp" width="16%" alt="Irene">
<img src="docs/assets/screenshots/irenestep-night.webp" width="16%" alt="Irene offers a small step">
<img src="docs/assets/screenshots/aboutirene-night.webp" width="16%" alt="About Irene">
<img src="docs/assets/screenshots/journal-night.webp" width="16%" alt="Write it down">
<img src="docs/assets/screenshots/pages-night.webp" width="16%" alt="Your pages">
<img src="docs/assets/screenshots/screening-night.webp" width="16%" alt="Mood and worry check">
</p>

**Day**

<p align="center">
<img src="docs/assets/screenshots/welcome-day.webp" width="16%" alt="Welcome">
<img src="docs/assets/screenshots/today-day.webp" width="16%" alt="Today">
<img src="docs/assets/screenshots/signal-day.webp" width="16%" alt="Early Signal">
<img src="docs/assets/screenshots/checkin-day.webp" width="16%" alt="Check-in">
<img src="docs/assets/screenshots/pattern-day.webp" width="16%" alt="Pattern">
<img src="docs/assets/screenshots/practices-day.webp" width="16%" alt="Practices">
</p>
<p align="center">
<img src="docs/assets/screenshots/irenestart-day.webp" width="16%" alt="Irene">
<img src="docs/assets/screenshots/irenestep-day.webp" width="16%" alt="Irene offers a small step">
<img src="docs/assets/screenshots/aboutirene-day.webp" width="16%" alt="About Irene">
<img src="docs/assets/screenshots/journal-day.webp" width="16%" alt="Write it down">
<img src="docs/assets/screenshots/pages-day.webp" width="16%" alt="Your pages">
<img src="docs/assets/screenshots/screening-day.webp" width="16%" alt="Mood and worry check">
</p>

<p align="center"><img src="docs/assets/night-and-day.webp" alt="Today and Irene in Night and in Day" width="92%"></p>

MindMate opens in **Night**. On the Me tab you can pick **Day**, or **Auto**,
which follows the clock: Day from 6 am to 6 pm, Night after. The layout adapts
from small phones to tablets and wide windows.

<details>
<summary><b>The safety path</b> (a scripted test message)</summary>
<br>
A message that matches the crisis phrases is never sent to a model. Irene shows
the help card at once and replies with fixed text written ahead of time.
<p align="center">
<img src="docs/assets/screenshots/irenecrisis-night.webp" width="22%" alt="The help card with Tele-MANAS 14416 and the fixed reply">
<img src="docs/assets/screenshots/irenecrisis-day.webp" width="22%" alt="The same in the Day theme">
</p>
</details>

## Irene: the heart of MindMate

Irene is the part of MindMate that is most worth reading about. She is an AI
companion engineered like a safety-critical service: **the model writes the
words; code decides everything that matters.**

<table>
<tr>
<td width="25%"><img src="docs/assets/screenshots/irenestart-night.webp" alt="Irene's welcome"></td>
<td width="25%"><img src="docs/assets/screenshots/irenestep-night.webp" alt="A chat with Irene that ends in one real, small step"></td>
<td width="25%"><img src="docs/assets/screenshots/aboutirene-night.webp" alt="About Irene: what she can and cannot do, and what she is shown"></td>
<td>

| Code decides | The model writes |
| --- | --- |
| Is it a crisis, and what the reply says | The warm, short reply in your language |
| Which responder answers | Nothing about quotas, safety or actions |
| How many messages you can use | |
| Which real in-app step may be offered | |
| What is allowed on screen | |

</td>
</tr>
</table>

**What makes it engineering, not a chat wrapper**

| | |
| --- | --- |
| **Safety first, twice** | Phrase rules in English, Hindi and Hinglish run on the phone *and* the server, then a safety classifier. A crisis message gets a fixed, reviewed reply and Tele-MANAS 14416. **It never reaches a model.** The finished reply is checked again, and an unsafe or cut-off one is retracted and replaced. |
| **A reply always comes** | A ladder of responders with per-person budgets and a circuit breaker, ending in **steady mode**: 650 hand-written replies chosen by a scorer, on the server and on the phone, so Irene answers even offline. |
| **The model is a replaceable part** | One small streaming interface. Providers can be swapped or reordered without touching safety, quotas or suggestions ([ADR 0009](docs/adr/0009-model-as-a-replaceable-part.md)). |
| **Suggestions that cannot be invented** | Retrieval over a catalogue of 17 real things in the app, only the top three offered to the model, a marker cut from the stream, and the id validated before the app sees it ([ADR 0010](docs/adr/0010-retrieval-then-validated-action.md)). |
| **Private by construction** | Context is opt-in and never includes notes or journal pages; chats stay on the phone; logs never contain message text. |
| **Calm conduct, no improvising** | Abuse, sexual messages and "ignore your rules" get fixed, escalating replies with no model call; a person describing something done to them is believed, never answered with a boundary. |
| **Measured, not assumed** | 141 labelled steady-mode cases, 42 retrieval cases, a 12-phrasing held-out set (wrong card 0 of 12, CI fails above 20%) and 17 scripted conversations run on every pull request. |

```mermaid
flowchart LR
  A["Message"] --> B["Safety gate"] --> C["Conduct check"] --> D["Context (opt-in)"] --> E["Retrieval"] --> F["Prompt"] --> G["Reply ladder"] --> H["Stream filter"] --> I["Validate"] --> J["Reply safety check"] --> K["Reply + one real step"]
  B -- "crisis" --> X["Fixed reply, no model"]
  G -. "offline / Worker down" .-> Y["Steady mode on the phone"] --> K
```

Read more: **[docs/IRENE.md](docs/IRENE.md)** (the full design, with the
suggestion protocol as a sequence diagram and every measurement) and
**[docs/AI_USAGE.md](docs/AI_USAGE.md)** (where AI is used, where it is
deliberately not, the controls around it, and how AI helped build the project).

## Install

Open **[siddhant-17-codes.github.io/mindmate](https://siddhant-17-codes.github.io/mindmate/)**
on your Android phone, or read the [install guide](docs/INSTALL.md) (it
explains the two Android prompts you will see and how to verify the file).
Every release is built by CI from a tag on `main`, signed with one key, and
published with checksums and a build attestation.

| Compatibility | |
| --- | --- |
| Android | 6.0 (API 23) and newer. Built and targeted for Android 15 (API 35). Targeting Android 17 (API 37) is planned for 1.1.0. |
| Processors | arm64-v8a, armeabi-v7a and x86_64, as separate files, plus one universal file |
| Screens | Phones first; tablets and wide windows get a centred column |
| Not available | iPhone and iPad (Android only for now) |

## Architecture

```mermaid
flowchart LR
  subgraph Phone["Android phone"]
    APP["Flutter app<br/>Riverpod · go_router"]
    CORE["mindmate_core<br/>pure Dart"]
    APP --- CORE
  end
  APP -- "sign in" --> F1["Firebase Auth"]
  APP -- "owner-only rules" --> F2[("Cloud Firestore")]
  APP -- "HTTPS + ID token · SSE" --> W["Cloudflare Worker<br/>quotas · safety · reply ladder"]
  W --> G["Tier 1<br/>hosted LLM"]
  W --> L["Tier 2 + safety<br/>open models on the edge<br/>(Llama 3.1, Llama Guard 3)"]
  W --- DO[("Durable Object<br/>per-user quotas")]
  APP -- "update check" --> GH["GitHub Releases"]
```

**The reply ladder.** Every Irene message takes the best path that is available
right now:

```mermaid
flowchart TD
  M["Message"] --> S{"Safety rules<br/>on the phone"}
  S -- "crisis" --> C["Fixed reviewed reply + Tele-MANAS 14416<br/>no model"]
  S -- "ok" --> W{"Worker reachable?"}
  W -- "no" --> P["Steady mode on the phone"]
  W -- "yes" --> G{"Tier 1: hosted LLM"}
  G -- "failed, skipped or over budget" --> L{"Tier 2: open model on the edge"}
  L -- "failed or skipped" --> T["Steady mode on the Worker"]
  G --> R["Reply safety check"]
  L --> R
  R -- "unsafe" --> X["Retract and replace with a steady reply"]
```

**Three ideas carry the design**

1. **Logic lives outside the UI.** Scores, Early Signal, safety rules and
   steady replies are pure Dart in `packages/mindmate_core`, tested with no
   Flutter and no network.
2. **A reply always comes.** And crisis handling is fixed, reviewable text, not
   generated text.
3. **Data is isolated by rules, not by hope.** Everything personal lives under
   `users/{uid}`; Firestore rules allow only that user to touch it, and CI
   proves it against the emulator.

The full story, with sequence diagrams for sign-in, check-in, Early Signal,
the Irene pipeline, export and erase, the journal, the update check and the
release pipeline, is in **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)**. The
reasons behind each choice are in **[docs/adr](docs/adr/README.md)**.

## Tech stack

| Area | Choice |
| --- | --- |
| App | Flutter 3.29, Dart 3.7, Riverpod, go_router, Material 3 with a custom Night/Day design system |
| Data | Firebase Auth, Cloud Firestore, Crashlytics (Spark plan) |
| Backend | Cloudflare Worker (Hono, TypeScript), a Durable Object with SQLite for quotas |
| AI | A provider-independent reply ladder: a hosted LLM (swappable; a Flash-Lite model chain today), an open model on Cloudflare Workers AI (Llama 3.1 8B), a Llama Guard 3 safety classifier, and a hand-written steady-mode bank of 650 replies |
| Quality | 690+ automated tests, `dart analyze --fatal-infos`, CodeQL, full-history secret scan, Dependabot, an APK size budget (80 MB) |
| Release | GitHub Actions: signed split APKs, SHA-256 sums, build provenance, an in-app update check |

## How to read this codebase

In this order; each file builds on the ones before it:

1. [`lib/main.dart`](lib/main.dart): startup, Firebase, providers, the router and the adaptive frame.
2. [`lib/app/router.dart`](lib/app/router.dart) and [`lib/controllers/auth_controller.dart`](lib/controllers/auth_controller.dart): every route and the one object that decides where you land after sign-in.
3. [`packages/mindmate_core/lib/src/access_gate.dart`](packages/mindmate_core/lib/src/access_gate.dart): the rule for "verify, onboard, or home".
4. [`packages/mindmate_core/lib/src/early_signal.dart`](packages/mindmate_core/lib/src/early_signal.dart): the detector, then [`docs/EARLY_SIGNAL.md`](docs/EARLY_SIGNAL.md).
5. [`packages/mindmate_core/lib/src/safety_rules.dart`](packages/mindmate_core/lib/src/safety_rules.dart) and [`shared/safety/phrases.json`](shared/safety/phrases.json): the safety gate.
6. [`packages/mindmate_core/lib/src/irene_steady.dart`](packages/mindmate_core/lib/src/irene_steady.dart) and [`shared/irene/responses.json`](shared/irene/responses.json): steady mode.
7. [`backend/src/app.ts`](backend/src/app.ts): the whole Worker request, in order.
8. [`backend/src/quota-do.ts`](backend/src/quota-do.ts) and [`backend/src/breaker.ts`](backend/src/breaker.ts): exact quotas and the circuit breaker.
9. [`firebase/firestore.rules`](firebase/firestore.rules) and [`firebase/test/rules.test.js`](firebase/test/rules.test.js): the security model and its tests.
10. [`lib/services/api/companion_api.dart`](lib/services/api/companion_api.dart): the SSE client.
11. [`lib/features/irene/irene_chat.dart`](lib/features/irene/irene_chat.dart): the chat controller that joins the safety gate, the API and steady mode.
12. [`lib/features/today/today_page.dart`](lib/features/today/today_page.dart) and [`lib/ui/adaptive.dart`](lib/ui/adaptive.dart): the home screen and how it adapts from phones to tablets.
13. [`packages/mindmate_core/lib/src/account_data.dart`](packages/mindmate_core/lib/src/account_data.dart) and [`journal_sync.dart`](packages/mindmate_core/lib/src/journal_sync.dart): export, erase and phone-first writing.
14. [`test/irene_test.dart`](test/irene_test.dart) and [`test/fakes.dart`](test/fakes.dart): how every external service is faked.
15. [`.github/workflows/release.yml`](.github/workflows/release.yml): a tag becomes a signed release.

## Algorithms and techniques

Every row is read from the code. S is the number of steady situations and K
the keys per situation; P and L are phrases and text length.

| Stage | Technique | Key parameters | Complexity | Why this choice | File |
| --- | --- | --- | --- | --- | --- |
| Your normal | Robust statistics: **median** and **MAD** of mood over the 28 days before the last 7 | MAD x 1.4826, floor 0.8; needs 10 baseline and 4 recent check-ins | O(n log n), n at most 28 | One extreme day must not move "normal"; the floor stops steady people being flagged for tiny changes | `early_signal.dart` |
| Drift | Count of low days **and** an **EWMA** trend, confirmed over 2 days | z of -1.0 or lower on 4 of 7 days; EWMA alpha 0.3, z -1.0 or lower; 2 days | O(7) | The count catches "most days low", the EWMA catches "low now"; either alone false-alarms | `early_signal.dart` |
| Drop | Mean of the last 3 days against the baseline | z of -2.5 or lower | O(1) | A fast fall needs a stricter rule than drift | `early_signal.dart` |
| Missed | Run of absent days, gated by the habit rate | 3 days; habit 70% or more | O(7) | Silence only means something for someone who normally checks in | `early_signal.dart` |
| Alert hygiene | Per-kind cooldown | 5 days | O(1) | Never repeat the same card daily | `early_signal.dart` |
| Questionnaires | PHQ-9 (0 to 27) and GAD-7 (0 to 21), standard sum scoring and severity bands | Bands at 5, 10, 15 (PHQ-9 also 20) | O(items) | Validated, free-to-use instruments instead of home-made scores | `screening.dart` |
| Safety gate | Normalise (lowercase, unify apostrophes, strip punctuation, keep Devanagari), remove idioms, then padded-phrase search. A negated phrase "explains" a crisis phrase only where its span covers it | 43 crisis, 21 elevated, 6 negated phrases, 10 idioms; English, Hindi, Hinglish | O(P x L) | Deterministic and reviewable; padding stops "die" matching inside "diet"; span coverage stops "I don't want to die" hiding a separate crisis phrase | `safety_rules.dart`, `rules.ts` |
| Server safety | Llama Guard 3 on the user text, and again on the finished reply | S11 (self-harm) is treated as crisis; 200 checks a day per user | one model call | A second, independent layer; the reply check catches a model that goes wrong | `backend/src/safety` |
| Steady mode | Phrase-key scoring: each key scores 1 plus 0.5 per extra word; the two or three earlier user messages count at 0.4 only when the latest matches nothing | Minimum score 1.0; 104 situations, 650 replies | O(S x K) | No model needed, explainable, measurable | `irene_steady.dart` |
| Reply variety | **FNV-1a** hash of the message picks a variant not already said | Same hash on phone and Worker | O(L) | Identical answers on both sides, no repeats, no randomness to test around | `irene_steady.dart` |
| Reply ladder | Ordered failover with per-tier budgets and a **circuit breaker** | tier 1 budget 80 a day per user, tier 2 budget 10, abuse ceiling 400 | O(tiers) | Nobody is cut off; one provider failing does not slow every message | `app.ts`, `breaker.ts` |
| Quotas | A **Durable Object** per person with SQLite, counted per UTC day | rows older than 7 days pruned | O(1) | Exact under concurrency, unlike read-modify-write on a key-value store | `quota-do.ts` |
| Auth | RS256 JWT verification against Google's public keys (JWKS) | issuer, audience, email verified | O(1) after key fetch | Works on the edge runtime without the Admin SDK | `auth.ts` |
| Streaming | Server-sent events parsed across arbitrary chunk boundaries | events: risk, model, delta, retract, done | O(bytes) | Replies start in the first second; a retraction can be shown cleanly | `companion_events.dart` |
| Local-first journal | Write to the phone, then upload; unsynced set retried | pending pages keep the phone version on merge | O(pages) | A page is never lost to a bad signal | `journal_sync.dart` |
| Erase | Children first, profile last | idempotent | O(documents) | An interrupted erase can simply be run again | `account_data.dart` |
| Update check | Compare `major.minor.patch` of the latest release tag | 8 second timeout | O(1) | Sideloaded apps do not update themselves | `update_check.dart` |
| Adaptive layout | Height-driven scale `room = clamp((height - 700) / 220, 0, 1)`; a centred column on wide windows | column 720, 960 on wide windows; two columns from 900 | O(1) | Card gaps stay fixed; spare height goes into the sky header so nothing floats | `adaptive.dart` |

### In plain words

Each day you rate your mood from 1 to 5. MindMate keeps a quiet running idea of
your usual (the middle value of your four weeks before the last one) and how
much you normally wobble. If most of this week sits clearly below that, and
the trend is still down, it says so, shows the numbers, and suggests reaching
out. Sudden falls and long silences have their own rules. A cooldown and a
two-day confirmation keep it quiet the rest of the time.

When you talk to Irene, the first thing that happens is a check for crisis
language, on the phone, before anything is sent. If it is clear, the message
goes to a small server that checks who you are, how many messages you have
used today, and safety again, then asks the best available language model.
If a model is out of quota or down, the next one answers, and if none can,
a hand-written responder does. You never see a "limit reached" message.

### Under the hood

Early Signal's baseline uses median and MAD instead of mean and standard
deviation because one outlier day moves the mean and inflates the deviation,
which would make the detector least sensitive right after a very bad day. The
recent 7 days are excluded from the baseline so a bad week cannot hide itself.
Drift requires both a count and an EWMA condition and two consecutive days of
evidence, which trades a slower catch of gradual declines (median 19 days on
simulated users) for about 0.12 false alarms a month on stable users. The Dart
implementation is a line-for-line port of a Python reference, and 200 frozen
simulated users with their expected signals fail the test suite if the two
ever disagree.

The Worker is stateless except for a Durable Object per person, which
serialises quota counting, and one shared Durable Object that holds the circuit
breaker. A small in-memory cache in front of the breaker means most messages
do not pay a round trip to check it.

### What would change at a larger scale

These are **not used** today. A paid AI tier with budget alarms instead of free
quotas. A clinician-reviewed steady-mode bank and an evaluation set labelled by
counsellors, not by me. An opt-in, anonymised dataset to tune Early Signal on
real people. A thin API in front of Firestore for any feature that needs to
look across users. Server-driven push notifications instead of local
reminders. An embedding-based matcher in steady mode, kept behind the same
measured test cases. More in
[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md#15-what-i-would-change-at-larger-scale).

## Engineering decisions

Each of these is a real problem found in the audits or the build, what I did,
why, and where the test is.

**1. A 603 MiB app that could not be released**

- *Problem:* the first audit measured a release APK of **603.6 MiB**, 93.9% of
  it 567 MiB of bundled MP3s, some from third-party podcasts with no licence
  in the repository. That blocks a normal release and makes every build slow.
- *What I did:* removed all third-party audio, composed original music in code
  (`tools/music/compose.py`, rendered with FluidSynth and the MIT-licensed
  MuseScore General SoundFont, so nothing needs a credit), decoded large
  images at the size they are drawn (the splash logo was decoded at 4267 px for
  an 88 dp slot), and added a size budget to CI.
- *Why:* a portfolio app people cannot install is not a portfolio app, and
  licences should be a decision, not an accident. A budget in CI stops the size
  creeping back.
- *Result and tests:* the arm64 release APK is about 72 MB, and CI fails above
  80 MB (`ci.yml`, "APK size limit"). `test/sized_image_test.dart`,
  `test/licences_test.dart`.

**2. An unverified account could get into the app**

- *Problem:* the audit found paths that let a user with an unverified email
  reach the home screen (for example the back arrow on onboarding). The Worker
  also needed to refuse such accounts.
- *What I did:* one rule, `access_gate`, decides the destination for every
  signed-in user (verify email, onboarding or home), applied after every auth
  event by a single `AuthController`; the Worker refuses unverified password
  accounts with `403 email_not_verified`.
- *Why:* routing decisions scattered across screens are how that hole appeared.
  One pure function makes the rule testable, and enforcing it on the server too
  means a script with a token cannot skip it.
- *Tests:* `packages/mindmate_core/test/auth_gate_test.dart`,
  `test/router_test.dart`, `backend/test/auth.test.ts`.

**3. A negation could hide a real crisis phrase**

- *Problem:* the original rule said "if the message contains a negated phrase
  such as *I don't want to die*, downgrade the risk", so a message that
  contained that phrase *and* a separate crisis phrase slipped through. Earlier
  crisis turns were also being sent back to the model as history, and the
  phrase list could still be loading when the first message was sent.
- *What I did:* negation now explains a crisis phrase **only where its span
  covers it** (a second, separate phrase still counts); crisis turns stay out of
  model history; the check waits for the phrase list; the finished reply is
  checked and retracted if unsafe; journal text is checked too, so a page that
  sounds like a crisis shows the help card.
- *Why:* in a safety feature the failure that matters is the missed crisis, not
  the false alarm. Each fix is a regression test, so it stays fixed.
- *Tests:* `packages/mindmate_core/test/safety_rules_test.dart`,
  `backend/test/rules.test.ts`, and `shared/safety/cases.json` (run on both sides).

**4. "A reply always comes"**

- *Problem:* the chat took 30 to 40 seconds before the first word, and when the
  free AI quota ran out it showed an error, exactly when someone had just opened up.
- *What I did:* a measured investigation first (the Worker answers `/health` in
  under 2 seconds, so cold start was not the cause; per-step timing is now
  recorded by `timing.ts`), then the ladder: a hosted model, an open model on the edge, steady mode on
  the Worker, steady mode on the phone, with per-tier budgets and a circuit
  breaker, and a no-model steady bank of 650 replies measured against 141
  labelled messages.
- *Why:* the worst moment to fail is the moment of disclosure. Budgets instead
  of hard limits mean nobody is cut off, only moved down a rung.
- *Tests:* `backend/test/ladder.test.ts`, `backend/test/steady.test.ts`,
  `backend/test/evals.test.ts`,
  `packages/mindmate_core/test/irene_steady_test.dart`, `test/irene_test.dart`.

**5. From GetX to Riverpod and go_router**

- *Problem:* the original app used GetX: eight eagerly created global
  controllers, services that navigated and showed snackbars themselves, and the
  routing hole in decision 2. Ten tests covered about 7,400 live lines.
- *What I did:* migrated screen by screen behind a new design system, then
  removed GetX completely. Every store, stream and service is now a provider a
  test can replace; one router; one `AuthController`.
- *Why:* explicit dependencies are what make tests possible. The count went from
  10 tests to 238 app tests (and 402 for the extracted domain package).
- *Tests:* `test/router_test.dart`, `test/fakes.dart`, and every widget test.

**6. Pull the domain out of Flutter**

- *Problem:* scoring, safety and detection logic was tangled with widgets, so it
  could only be tested through the UI.
- *What I did:* `packages/mindmate_core` is pure Dart with no Flutter, Firebase
  or HTTP. It declares small interfaces (`KeyValues`, `AccountStore`,
  `JournalLocalCopy`) and the app plugs in the real thing.
- *Why:* 402 tests run in seconds, the Early Signal engine can be verified
  against a Python reference, and the same code could serve another client
  unchanged.

**7. Exact quotas on a free edge platform**

- *Problem:* counting "messages today" with a read then a write on a key-value
  store loses counts under concurrent requests.
- *What I did:* one Durable Object per person with SQLite storage; `consume()`
  reads and increments inside the object, which serialises access. Rows older
  than a week are pruned. A single shared object holds the circuit breaker.
- *Why:* a Durable Object gives single-threaded consistency without running a
  database. In tests the same interface is satisfied by an in-memory class.
- *Tests:* `backend/test/quota.test.ts`.

**8. Release engineering from nothing**

- *Problem:* the app was debug-signed, used the package id `com.example.mindmate`
  and targeted Android 13, so it could not be released or updated safely.
- *What I did:* a real package id and Firebase registration, a release key kept
  out of git, R8 shrinking and obfuscation, Crashlytics with an off switch, an
  in-app update check, and a release workflow that builds **only** from a tag on
  `main`, checks the tag against `pubspec.yaml`, refuses a debug-signed APK, and
  publishes SHA-256 sums plus build provenance. `targetSdk` moved to 35 so newer
  phones stop warning about an older Android version.
- *Why:* if anyone but CI can produce a release, "signed" means little.
- *Tests:* `test/update_check_test.dart`, `test/crash_reporting_test.dart`; the
  release workflow verifies its own output.

**9. A public repository with a public Firebase key**

- *Problem:* a secret scanner on the full git history rightly flagged the
  Firebase client key, and the audit also found an old API key from a removed
  feature in history.
- *What I did:* the unused feature and key were removed from the code; the
  scanner runs on every pull request and weekly; a `.gitleaks.toml` allow-list
  exempts exactly two files that hold public client configuration, with the
  reason written in the file. Data access is controlled by Firestore rules, not
  by hiding the key.
- *Why:* an allow-list for the one legitimate case keeps the scanner loud for
  everything else. See [`docs/SECURITY.md`](docs/SECURITY.md).

**10. Keep health data out of places it leaks**

- *Problem:* Android's default backup would copy the on-device store, "export"
  copied everything to the clipboard where clipboard history and other apps can
  read it, and the journal lived only in memory.
- *What I did:* `allowBackup=false`; export is a shared file; the journal is
  written to the phone first and backed up to the person's own account, with
  per-account local keys so signing out does not leak the previous user's data.
- *Tests:* `packages/mindmate_core/test/journal_sync_test.dart`,
  `local_data_test.dart`, `account_data_test.dart`, `firebase/test/rules.test.js`.

**11. One layout for phones and tablets, without floating cards**

- *Problem:* on taller phones the Today cards left an empty band above the
  dock, and a first fix that simply spread the gaps would have made tablets look
  like tiles floating in space.
- *What I did:* kept card gaps fixed and gave the spare height to the sky header
  (capped, so it still looks designed); on wide windows the app sits in a
  centred column and Today uses two columns. Verified by rendering the real
  screens at small, tall and tablet sizes in CI, and by layout tests at seven
  window sizes.
- *Why:* proportions should change in the one place designed to absorb change.
- *Tests:* `test/adaptive_layout_test.dart`.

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

The Firebase client configuration is committed on purpose; see
[docs/SECURITY.md](docs/SECURITY.md#about-the-firebase-api-key-in-the-repository).
To run against your own Firebase project, replace
`android/app/google-services.json` and `lib/firebase_options.dart`, and deploy
`firebase/firestore.rules`.

### Test

```bash
make test                                        # everything below
flutter analyze && flutter test                  # app
cd packages/mindmate_core && dart test           # domain logic
cd backend && npm ci && npm test                 # Worker
cd firebase && npm ci && npm run test:emulator   # rules (needs Java)
```

More in [docs/TESTING.md](docs/TESTING.md) and [CONTRIBUTING.md](CONTRIBUTING.md).
Releasing is in [docs/RELEASING.md](docs/RELEASING.md).

## Status and limits

**MindMate 1.0 is released** as signed APKs on
[GitHub Releases](https://github.com/siddhant-17-codes/mindmate/releases), with
the backend on Cloudflare and data on Firebase. Everything runs on free tiers,
which sets its limits:

- **Free AI quotas.** The free tiers of the model providers can run out or change.
  That is exactly what the ladder is for, but replies then come from steady
  mode, which is warm rather than clever.
- **Steady mode and the Hindi wording are not clinician-reviewed.** They were
  written by me. A counsellor review is planned, and no review is claimed until
  it has happened.
- **Early Signal is tuned on simulated people**, not clinical data (about 0.12
  false alarms a month on stable simulated users; sudden drops caught in 100%
  of cases in a median 4.5 days; gradual declines in 90% in a median 19 days).
- **Android only.** iOS needs a paid Apple developer account.
- **Sideloaded.** Android shows install prompts; there is no Play Store listing
  yet (a one-time fee and a closed test).
- **Tablets and foldables** are verified by automated layout tests and CI
  renders at several sizes, not on real hardware.
- **No external penetration test.** The two self-audits and the fixes are in
  [`docs/audits`](docs/audits/).
- **The Worker and the Firestore rules are deployed by hand,** deliberately,
  because they change what may happen to people's data.
- **The source is MIT-licensed.** The app name, logo and icon are mine; a future Play Store release may use a different licence for new work.

## Roadmap

1. **Android 17 (API 37) and a toolchain upgrade**, then release 1.1.
2. **A "This week" summary** of check-ins, using the same engine.
3. **Counsellor review** of steady-mode replies, the Hindi wording and the
   boundary replies, followed by an honest note in the app.
4. **Screens for the rest** (circle, safety plan, the Early Signal sheet) and a
   labelled evaluation of steady mode by a second person.
5. **Play Store listing** once there is a reason to pay for one.

## Documentation

Index: [docs/README.md](docs/README.md).

| | |
| --- | --- |
| [Architecture](docs/ARCHITECTURE.md) | Layers, data model, sequence diagrams, offline behaviour, deployment, pipeline |
| [Early Signal deep dive](docs/EARLY_SIGNAL.md) | The detector from the idea to a worked example and a glossary |
| [Irene in depth](docs/IRENE.md) | The flagship: the principle, the pipeline, the suggestion protocol, the measurements, then the full design |
| [How AI is used](docs/AI_USAGE.md) | Where AI is used, where it is deliberately not, controls, and how AI helped build it |
| [Decision records](docs/adr/README.md) | Why each major choice was made, and what it cost |
| [Product plan](docs/PRODUCT.md) | Who it is for, principles, what it will not do |
| [Security](docs/SECURITY.md) · [policy](SECURITY.md) | Threat model and how to report a problem |
| [Privacy](docs/PRIVACY.md) | What is stored, where, and who can see it |
| [Testing](docs/TESTING.md) · [Releasing](docs/RELEASING.md) | How quality is kept and how a release is made |
| [Install guide](docs/INSTALL.md) | Getting the app on a phone, verifying the file |
| [Release notes](docs/releases/) | What changed in each version |
| [Audits](docs/audits/AUDIT-2.md) | Self-audits and what was fixed |
| [Backend](backend/README.md) | Endpoints, safety pipeline, deployment |

## Licence

[MIT](LICENSE) © Siddhant Thakur

## About

Built by **Siddhant Thakur** as an MCA major project and then taken to
production quality as a portfolio project. Feedback:
[mindmateappsupport@gmail.com](mailto:mindmateappsupport@gmail.com).

**History.** MindMate began as a college team project. Insha Sadaf wrote the
first chatbot screen in May and June 2025 (you will see her commits in the
history). The app was later rebuilt around Irene, and none of that original
code remains in the current version.
