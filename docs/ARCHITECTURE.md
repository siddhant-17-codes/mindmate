# MindMate architecture

This is the one document to read to understand how MindMate is built and why.
Every diagram below matches the code in this repository. Where a design choice
has a real alternative, it links to a decision record in [`adr/`](adr/).

**Contents**

1. [The system in one picture](#1-the-system-in-one-picture)
2. [Layers inside the app](#2-layers-inside-the-app)
3. [Who decides where you land: sign-in and routing](#3-sign-in-and-routing)
4. [The daily check-in and Early Signal](#4-the-daily-check-in-and-early-signal)
5. [Talking to Irene: the reply ladder](#5-talking-to-irene-the-reply-ladder)
6. [The data model](#6-the-data-model)
7. [The backend (Cloudflare Worker)](#7-the-backend-cloudflare-worker)
8. [Shared contracts: one file, two languages](#8-shared-contracts-one-file-two-languages)
9. [Offline behaviour](#9-offline-behaviour)
10. [Account export and erase](#10-account-export-and-erase)
11. [The journal: phone first](#11-the-journal-phone-first)
12. [The update check](#12-the-update-check)
13. [Deployment](#13-deployment)
14. [Build, test and release pipeline](#14-build-test-and-release-pipeline)
15. [What I would change at larger scale](#15-what-i-would-change-at-larger-scale)

---

## 1. The system in one picture

MindMate is an Android app (Flutter) with a very small backend. The phone does
most of the work. The backend exists for the two things a phone cannot do
safely: hold secrets (the AI key) and enforce limits per person.

```mermaid
flowchart LR
  subgraph Phone["Android phone"]
    APP["Flutter app<br/>(Riverpod, go_router)"]
    CORE["mindmate_core<br/>pure Dart: scores, Early Signal,<br/>safety rules, steady replies"]
    LOCAL[("On-device storage<br/>chat history, drafts,<br/>settings")]
    APP --- CORE
    APP --- LOCAL
  end

  subgraph Google["Firebase (Spark plan, free)"]
    AUTH["Authentication<br/>email + Google"]
    FS[("Cloud Firestore<br/>users/{uid}/...")]
    CRASH["Crashlytics"]
  end

  subgraph Edge["Cloudflare (free plan)"]
    W["Worker API<br/>Hono + TypeScript"]
    DO[("Durable Object<br/>per-user daily quotas")]
    WAI["Workers AI<br/>Llama Guard 3, Llama 3.1 8B"]
    W --- DO
    W --- WAI
  end

  LLM["Hosted LLM API<br/>(tier 1, swappable)"]
  GH["GitHub Releases<br/>(APK downloads, update check)"]

  APP -- "sign in" --> AUTH
  APP -- "reads and writes,<br/>checked by security rules" --> FS
  APP -- "crash reports<br/>(no personal data)" --> CRASH
  APP -- "HTTPS + Firebase ID token<br/>server-sent events" --> W
  W -- "verify token<br/>(Google public keys)" --> AUTH
  W -- "streamed reply" --> LLM
  APP -- "is there a newer version?" --> GH
```

**Why this shape**

| Decision | Reason |
| --- | --- |
| Logic lives in a pure-Dart package, not in widgets | It runs with no Flutter and no network, so 400+ tests run in seconds and the same code runs on the phone and in tests. |
| The phone talks to Firestore directly; no custom CRUD API | Security rules do the authorisation. Less code to build, host and attack. See [ADR 0002](adr/0002-firestore-rules-not-an-api.md). |
| A Worker only for AI | The model provider's key must never ship in an APK, and quotas need a trusted place to count. |
| Everything runs on free tiers | MindMate is a portfolio project that must cost nothing to keep alive. Design choices (quotas, fallback, small payloads) follow from that. |

---

## 2. Layers inside the app

```mermaid
flowchart TB
  subgraph Presentation["Presentation  (lib/features, lib/ui)"]
    PAGES["Pages: Today, Pattern, Practices,<br/>Irene, Write, Me, Check-in, Screening"]
    UI["Design system widgets:<br/>MmCard, SkyHeader, MoonPhase, Dock"]
  end
  subgraph State["State and wiring  (Riverpod providers, AuthController)"]
    PROV["Providers: one per store or stream,<br/>overridable in tests"]
    AUTHC["AuthController<br/>owns every sign-in route decision"]
  end
  subgraph Services["Services  (lib/services)"]
    FSVC["Firebase stores:<br/>check-ins, journal, account"]
    API["CompanionApi<br/>(SSE client)"]
    MISC["Crash reporting,<br/>update check, reminders"]
  end
  subgraph Domain["Domain  (packages/mindmate_core, pure Dart)"]
    D1["Screening scores<br/>PHQ-9, GAD-7"]
    D2["Early Signal,<br/>Insights"]
    D3["Safety rules,<br/>Steady replies"]
    D4["Export and erase engine,<br/>journal sync, circle"]
  end

  PAGES --> PROV
  UI --> PAGES
  PROV --> FSVC
  PROV --> API
  PROV --> MISC
  AUTHC --> FSVC
  PAGES --> Domain
  FSVC --> Domain
  API --> Domain
```

**The rules that keep it clean**

- **Domain code never imports Flutter, Firebase or HTTP.** It takes plain data
  in and returns plain data out. Where it needs storage, it declares a small
  interface (for example `KeyValues`) and the app plugs in the real thing.
- **Every external thing is a provider that tests can replace.** A test
  swaps `checkinStoreProvider` for an in-memory list and the whole Today
  screen runs without Firebase. This is how 238 app tests run offline.
- **One object decides where the user goes.** `AuthController` listens to
  sign-in changes and makes every routing decision in one place, so screens
  never race each other by navigating on their own.

Folder map:

```
lib/
  app/            router, theme (Night and Day), app info
  controllers/    AuthController, splash timing
  features/       one folder per product area
    today/ checkin/ pattern/ signal/ practices/ irene/ write/ circle/ me/ auth/ reminders/ shell/
  services/       Firebase stores, companion API client, crash reporting, update check, local data
  screens/ widgets/ models/ utils/   screening flow, shared widgets, data models, helpers
  ui/             design system widgets, adaptive layout
packages/mindmate_core/   pure Dart domain logic (402 tests)
backend/                  Cloudflare Worker (51 tests)
firebase/                 Firestore security rules and their emulator tests
shared/                   JSON used by both Dart and TypeScript
tools/                    reference simulators and asset generators
```

---

## 3. Sign-in and routing

Email-and-password accounts must verify their email before they can use the
app or the AI. Google accounts arrive verified. The rule lives in
`mindmate_core` (`needsEmailVerification`) and the Worker applies the same
idea, so a script that has a token but no verified email is refused too.

```mermaid
sequenceDiagram
  autonumber
  participant U as Person
  participant S as Splash
  participant AC as AuthController
  participant FB as Firebase Auth
  participant R as Router

  U->>S: opens the app
  S->>S: plays the moonrise (at least 2.2 s)
  AC->>FB: listen to authStateChanges
  FB-->>AC: user or null (first event)
  AC->>AC: wait out the splash minimum<br/>(skipped if "reduce animations" is on)
  alt no user
    AC->>R: go to Welcome
  else password account, email not verified
    AC->>R: go to Verify email
  else first time
    AC->>R: go to Onboarding
  else
    AC->>R: go to Home (Today)
  end
  Note over AC: repeat events for the same user<br/>(token refresh, hot restart) are ignored
```

---

## 4. The daily check-in and Early Signal

The product idea is **"every question gives something back."** A check-in is
about 15 seconds: mood, energy, sleep, optional tags and a short note. It is
saved, and the app uses it straight away.

```mermaid
sequenceDiagram
  autonumber
  participant P as Person
  participant C as Check-in page
  participant FS as Firestore<br/>users/{uid}/checkins/{day}
  participant R as recentCheckinsProvider
  participant ES as EarlySignal engine<br/>(on the phone)
  participant T as Today / Pattern

  P->>C: taps mood, energy, sleep
  C->>FS: save (one document per day, validated by rules)
  FS-->>R: stream emits the new list
  R->>ES: recent check-ins (last 90 days loaded)
  ES->>ES: compare last 7 days with own 28-day baseline
  ES-->>T: zero or one signal, with the numbers behind it
  T-->>P: "Your mood has been lower than usual<br/>for 6 of the last 7 days" and a small step
```

### How Early Signal decides

Early Signal compares you with **yourself**, not with a population. It never
says "you are depressed"; it says "this is lower than your usual, and here is
why." The full method, with a worked example, is in
[EARLY_SIGNAL.md](EARLY_SIGNAL.md).

**Your usual** is the *median* of your mood over the 28 days before the last
week, and **how much you normally vary** is the *median absolute deviation*
(MAD, scaled by 1.4826 and never below 0.8). Median and MAD are used instead of
mean and standard deviation so one very bad or very good day does not move
"normal". The last 7 days are then judged against that.

| Signal | Meaning | Rule (defaults in `EarlySignalConfig`) |
| --- | --- | --- |
| Drift | Mood stays below your normal | At least 4 of the last 7 check-ins are 1 or more spreads below your median, **and** the smoothed trend (EWMA, alpha 0.3) is 1 or more spreads below, **and** that held on 2 consecutive days |
| Drop | A sudden fall | The average of your last 3 check-ins is 2.5 or more spreads below your median |
| Missed | You stopped checking in | 3 or more missed days in a row, when you normally check in on 70% or more of days |
| Screening rise | A questionnaire got worse | PHQ-9 up 5 points or more since the last one |

Safeguards against crying wolf: no signal until there are 10 baseline and 4
recent check-ins, the spread floor (so a very steady person is not flagged for
tiny changes), the 2-day confirmation, and a 5-day cooldown per kind.

Each signal carries the numbers behind it, so the app can always answer "why
am I seeing this?". The engine is deterministic: the same inputs always give
the same answer.

**How it was tuned.** `tools/early_signal_sim/` holds a Python reference
implementation and simulated people (personas). On the frozen set of 200
simulated users (120 days, change at day 60) stable users get about 0.12 false
alerts a month, sudden drops are caught in 100% of cases (median 4.5 days) and
gradual declines in 90% (median 19 days). The Dart engine is a line-for-line
port, and `shared/analytics/` holds fixtures that make both implementations
fail their tests if they ever disagree. See
[ADR 0005](adr/0005-early-signal-on-device.md).

---

## 5. Talking to Irene: the reply ladder

Irene is the AI companion. The design rule: **a reply always comes**, and a
message that sounds like a crisis never reaches a language model.

```mermaid
flowchart TD
  M["Person sends a message"] --> L1{"On-device safety rules<br/>(English, Hindi, Hinglish)"}
  L1 -- "crisis" --> CRISIS["Fixed, reviewed reply<br/>+ Tele-MANAS 14416 card<br/>no model is ever called"]
  L1 -- "ok or elevated" --> NET{"Worker reachable?"}
  NET -- "no" --> PS["Steady mode on the phone<br/>(same engine, works offline)"]
  NET -- "yes" --> W["Worker: verify token, count quota"]
  W --> L2{"Server safety:<br/>rules + Llama Guard 3"}
  L2 -- "crisis" --> CRISIS
  L2 -- "ok" --> T1{"Tier 1: hosted LLM<br/>(model chain)"}
  T1 -- "skipped or failed before first word" --> T2{"Tier 2: Workers AI<br/>Llama 3.1 8B"}
  T2 -- "skipped or failed" --> T3["Tier 3: Steady mode on the Worker<br/>no model"]
  T1 -- "streams reply" --> CHK
  T2 -- "streams reply" --> CHK
  CHK{"Reply safety check<br/>on the finished reply"} -- "unsafe" --> RET["Retract and replace<br/>with a steady reply"]
  CHK -- "safe" --> DONE["Shown to the person"]
  T3 --> DONE
  PS --> DONE
  RET --> DONE
```

### The same flow as a sequence

```mermaid
sequenceDiagram
  autonumber
  participant P as Person
  participant App as App (IrenePage)
  participant SR as SafetyRules (Dart)
  participant W as Worker /v1/chat
  participant Q as Quota (Durable Object)
  participant LG as Llama Guard 3
  participant M as Model tier (hosted LLM, then open model)

  P->>App: sends a message
  App->>SR: check(text) on the phone
  alt crisis
    SR-->>App: crisis
    App-->>P: fixed reviewed reply + help card (14416, 112)
    Note over App,W: Nothing is sent to any model
  else ok or elevated
    App->>W: POST history + message (+ optional pattern summary)<br/>Authorization: Bearer Firebase ID token
    W->>W: body under 64 KB, verify token, email verified
    W->>Q: consume("chat") against the abuse ceiling
    W->>SR: same phrase rules (shared JSON)
    W->>LG: classify the user text (counted in "safety")
    W-->>App: event risk {level}
    alt crisis on the server
      W-->>App: event delta (fixed reply), event done
    else continue
      loop each tier until one answers
        W->>Q: breaker open? per-user budget left?
        W->>M: stream(system prompt, history)
        M-->>W: first token (otherwise next tier)
        W-->>App: event model {name}
        M-->>W: text chunks
        W-->>App: event delta ...
      end
      W->>LG: check the finished reply
      opt reply is unsafe or broke off mid-sentence
        W-->>App: event retract, then a whole steady reply as delta
      end
      W-->>App: event done
    end
  end
  App->>App: save the turn in on-device history
  Note over App: If the Worker cannot be reached,<br/>the phone's own steady mode answers
```

Server-sent events are used because a reply should start appearing in the
first second, and because the client can show a retraction cleanly.

Key behaviours:

- **Tier choice is per message**, never switched mid-reply. A tier is skipped
  when its circuit breaker is open (the provider said its project-wide quota is
  spent), when the person is over that tier's daily budget, or when it fails
  before the first word.
- **Steady mode** is a deterministic responder written for MindMate: 104
  situations, 650 replies in English, Hindi and Hinglish, matched by phrase
  scoring with no model. It is why the app can promise an answer even with no
  network. It is measured against 141 labelled messages, and the phone and the
  Worker are tested against the same file so they give identical answers.
- **Streaming** uses server-sent events: `risk`, `model`, `delta` (pieces of
  the reply), `retract` (replace a reply that failed the final check) and
  `done`. The client parser tolerates chunks split anywhere.
- **Context is opt-in.** With the person's permission the phone builds a few
  plain sentences about the last 7 days and sends them. Free-text notes are
  never included, and chat history stays on the phone.

Irene is the flagship of the project; the full design, the suggestion protocol
and every measurement are in [`IRENE.md`](IRENE.md), and the overall approach to
AI is in [`AI_USAGE.md`](AI_USAGE.md). Details and the full list of tiers: [`IRENE.md`](IRENE.md) and
[`../backend/README.md`](../backend/README.md).

---

## 6. The data model

Everything personal lives under one path, `users/{uid}`, and only that user can
read or write it. There is no shared collection, which keeps the rules short
enough to test completely.

```mermaid
erDiagram
  USER ||--o{ CHECKIN : "checkins/{YYYY-MM-DD}"
  USER ||--o{ SCREENING : "screenings/{id}"
  USER ||--o{ SIGNAL : "signals/{id}"
  USER ||--o{ CIRCLE_PERSON : "circle/{id}"
  USER ||--o{ STEP : "steps/{id}"
  USER ||--o{ SESSION : "sessions/{id}"
  USER ||--o{ JOURNAL_PAGE : "journal/{id}"
  USER ||--o| SAFETY_PLAN : "safety/plan"
  USER ||--o| PLANNER : "planner/tasks"
  USER ||--o{ CHAT : "chats/{session}"
  CHAT ||--o{ MESSAGE : "messages/{id}"

  CHECKIN { int mood "1 to 5" int energy "1 to 5" float sleepHours string tags string note }
  SCREENING { string kind "phq9 or gad7" int score string band "plain-words band" }
  SIGNAL { string kind "drift, drop, missed, screening_rise" string level "gentle or suggest_circle" }
  CIRCLE_PERSON { string name string phone "max 5 people" }
```

Design points an interviewer may ask about:

- **One document per day** for check-ins (`checkins/{YYYY-MM-DD}`), so editing
  today's check-in is an overwrite, never a duplicate.
- **Screenings are immutable** (`update` is denied). A result is a record.
- **Rules validate shape and size**, not just ownership: field types, value
  ranges, maximum list lengths. A buggy or modified client cannot store junk.
- **Account export and erase** are one engine in `mindmate_core`
  (`account_data.dart`) that knows the layout but not the database, so the same
  code is tested in memory and used against Firestore.
- **Local-first journal**: a page is written to the phone first and backed up
  after, so a bad signal never loses writing (`journal_sync.dart`).

---

## 7. The backend (Cloudflare Worker)

```mermaid
flowchart LR
  REQ["POST /v1/chat"] --> A["Verify Firebase ID token<br/>(jose + Google JWKS)"]
  A --> V{"Email verified?"}
  V -- "no" --> E403["403"]
  V -- "yes" --> Q["Quota check<br/>Durable Object (SQLite)"]
  Q --> S["Safety pipeline"]
  S --> LAD["Reply ladder"]
  LAD --> SSE["Server-sent events<br/>back to the phone"]
```

- **Authentication without the Firebase Admin SDK.** Firebase ID tokens are
  RS256 JWTs. The Worker verifies signature, issuer and audience against
  Google's public keys, which works on the edge runtime.
- **Quotas are exact.** Each user has a counter in a SQLite-backed Durable
  Object, so counts are right even under concurrent requests. Limits reset at
  UTC midnight and are configured in `wrangler.toml`.
- **Everything external is injected** (`Deps` in `app.ts`), so all 51 backend
  tests run against fakes. They never call Google or Cloudflare.
- **Uptime check.** A scheduled workflow confirms `/health` answers and that
  `/v1/chat` refuses a caller with no sign-in.

---

## 8. Shared contracts: one file, two languages

Some rules must be identical on the phone (Dart) and the server (TypeScript).
Instead of keeping two copies in sync by hand, both read the same JSON in
`shared/`, and both are tested against the same expected cases.

| File | Used for | Test file |
| --- | --- | --- |
| `shared/safety/phrases.json` | crisis, elevated, negated phrases and idioms (EN/HI/Hinglish) | `shared/safety/cases.json` |
| `shared/irene/responses.json` | the steady-mode reply bank | `shared/irene/cases.json` |
| `shared/analytics/*.json` | Early Signal fixtures and personas | Dart engine vs Python reference |
| `shared/time/day_parts.json` | morning, afternoon, evening wording | both sides |

If someone edits a phrase list, both the Dart and the TypeScript tests must
still pass, or CI fails.

---

## 9. Offline behaviour

| Situation | What happens |
| --- | --- |
| No network, opening the app | Signed-in users still see Today, Pattern and Practices from what is already on the phone |
| No network, talking to Irene | The on-device safety rules still run, and steady mode answers |
| Network drops mid-reply | If the model had not started, the next tier answers; if it broke off mid-sentence the reply is retracted and replaced with a whole steady reply |
| Writing in the journal | Saved on the phone first, uploaded later |
| Backend unreachable | The app does not show an error for chat; steady mode on the phone answers |

## 10. Account export and erase

Both features use one engine in `mindmate_core` (`account_data.dart`). It knows
the *layout* (everything is under `users/{uid}`) but not the database; the app
plugs in Firestore and tests plug in memory.

```mermaid
sequenceDiagram
  autonumber
  participant P as Person
  participant Me as Me tab
  participant E as Export/erase engine (pure Dart)
  participant S as AccountStore (Firestore)

  P->>Me: Export my data
  Me->>E: AccountExporter.export(uid)
  loop each collection (checkins, screenings, signals, circle, steps, ...)
    E->>S: listDocs("users/{uid}/...")
  end
  E->>S: read chats and each chat's messages
  E-->>Me: JSON, format "mindmate-export-v1", oldest first
  Me-->>P: shared as a file named mindmate-export-DATE.json

  P->>Me: Delete my account (confirms)
  Me->>E: AccountEraser.erase(uid)
  E->>S: delete children first (messages, chats, all collections)
  E->>S: delete the profile document last
  E-->>Me: number of documents deleted
  Me->>Me: delete the sign-in account, clear this phone's copies
```

**Why children first, profile last:** if the run is interrupted, the profile
still exists, so "erase" can simply be started again and finish the job. The
export is shared as a file (not copied to the clipboard, which was an audit
finding because clipboard history is readable by other apps).

## 11. The journal: phone first

A journal page must never be lost to a bad signal.

```mermaid
sequenceDiagram
  autonumber
  participant P as Person
  participant J as JournalSyncStore
  participant L as Phone copy (per account)
  participant F as Firestore users/{uid}/journal

  P->>J: saves a page
  J->>L: write to the phone first
  J-->>P: saved (never waits for the network)
  J->>F: try to upload
  alt upload works
    J->>L: mark the page as backed up
  else offline or refused
    J->>L: keep it marked "not backed up"
    Note over J: retried when the journal opens<br/>or the next page is saved,<br/>with a visible count of unsynced changes
  end
  P->>J: opens the journal
  J->>L: loadLocal() shown at once
  J->>F: merge the online copy<br/>(a page with unsynced changes keeps the phone's version)
```

New journal text is also checked with the safety phrase rules, so a page that
sounds like a crisis shows the help card.

## 12. The update check

Android apps installed outside the Play Store do not update themselves, so the
app asks GitHub once on launch.

```mermaid
sequenceDiagram
  autonumber
  participant App as App (UpdateChecker)
  participant GH as GitHub Releases API
  participant P as Person

  App->>GH: GET /repos/siddhant-17-codes/mindmate/releases/latest<br/>(anonymous, 8 s timeout, nothing about the person)
  alt 200
    GH-->>App: tag_name "v1.0.3"
    App->>App: isNewer("v1.0.3", appVersion)? (compares major.minor.patch)
    opt newer
      App-->>P: "A new version is available" with the release link
    end
  else 404 (no release yet)
    App->>App: up to date
  else offline, slow or any other error
    App->>App: say nothing (never an error screen)
  end
```

## 13. Deployment

```mermaid
flowchart LR
  subgraph Dev["Developer"]
    PR["Pull request"]
  end
  subgraph GHub["GitHub"]
    CI["Actions: CI, security, uptime,<br/>release, pages"]
    REL["Releases (signed APKs)"]
    PAGES["GitHub Pages<br/>download page"]
  end
  subgraph CF["Cloudflare"]
    WK["Worker mindmate-api<br/>(wrangler deploy)"]
  end
  subgraph FB["Firebase project mindmate-application"]
    RU["Firestore rules<br/>(firebase deploy --only firestore:rules)"]
  end
  PR --> CI
  CI -- "tag vX.Y.Z" --> REL
  CI -- "site/ changes" --> PAGES
  PR -. "owner runs deliberately" .-> WK
  PR -. "owner runs deliberately" .-> RU
```

| Piece | How it is deployed | Secrets |
| --- | --- | --- |
| Android app | Release workflow on a tag | Signing key and passwords in GitHub encrypted secrets |
| Download page | `pages.yml` on changes to `site/` | None |
| Worker | `npx wrangler deploy` from `backend/`, by the owner | `GEMINI_API_KEY` as a Worker secret; non-secret settings in `wrangler.toml` |
| Firestore rules | `firebase deploy --only firestore:rules`, by the owner | None |

The Worker and the rules are deployed by hand on purpose: they change what is
allowed to happen to people's data, so a person presses the button.

---

## 14. Build, test and release pipeline

```mermaid
flowchart LR
  PR["Pull request"] --> CI
  subgraph CI["CI (required to merge)"]
    B["Backend: typecheck + tests"]
    F["Firestore rules<br/>(emulator)"]
    D["Dart engine: analyze, tests, format"]
    A["App: analyze, tests, build release APK,<br/>size budget 80 MB"]
  end
  CI --> SEC["Security: CodeQL + secret scan<br/>(also weekly)"]
  SEC --> MERGE["Squash merge to main"]
  MERGE --> TAG["Push tag vX.Y.Z"]
  TAG --> REL["Release workflow"]
  subgraph REL["Release workflow"]
    R1["Tag is on main and matches pubspec"]
    R2["Analyze + test"]
    R3["Restore signing key from secrets"]
    R4["Build split APKs + universal APK,<br/>R8 shrink + obfuscation"]
    R5["Refuse if debug-signed"]
    R6["SHA-256 sums + build provenance"]
    R7["Publish GitHub Release<br/>(notes from CHANGELOG)"]
    R1 --> R2 --> R3 --> R4 --> R5 --> R6 --> R7
  end
```

More detail: [`TESTING.md`](TESTING.md), [`RELEASING.md`](RELEASING.md).

---

## 15. What I would change at larger scale

Honest limits of the current design, and the next step for each:

| Today | Limit | Next step |
| --- | --- | --- |
| Free-tier model quotas | Project-wide quota can run out | Paid tier with budgets; the reply ladder already isolates this |
| Steady mode reviewed by the owner | Not yet reviewed by a clinician | Counsellor review before any public claim of clinical review |
| Early Signal runs on the phone | Cannot learn across people | An opt-in, anonymised evaluation set to tune thresholds |
| Android only | iOS needs a paid Apple account | The Flutter code already has iOS targets; release is the gap |
| Direct Firestore access | Hard to add cross-user features | A thin API in front for any feature that needs it |
