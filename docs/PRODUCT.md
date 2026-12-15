# MindMate product plan

> **Status (December 2026):** this is the original plan for the first public
> version, kept as written so decisions can be compared with it. Version 1.0 has
> shipped. For what is built and how, read [ARCHITECTURE.md](ARCHITECTURE.md);
> for what changed, [CHANGELOG.md](../CHANGELOG.md).

This document says what MindMate is for, what it will do in its first public
version, and what it will not do. Every feature and screen should be checked
against it. Code changes that do not serve it should not be made.

## 1. Who it is for and what it does

MindMate is for young people in India (13 and over) who are stressed, low or
anxious and are not seeing anyone about it. Most of them never reach a
counsellor. Help usually comes late, after weeks of feeling worse.

MindMate helps a person notice how they are doing, early, and do something
small about it. It is about self-awareness and early warning. It is not a
diagnosis, a treatment or a replacement for a counsellor.

One sentence: **MindMate notices when you are slipping, before you do, and
helps you take the next small step.**

## 2. Principles

1. **Every question gives something back.** If the app asks the user
   something, the answer must be saved and used: a pattern, a suggestion or a
   warning. Questions whose answers go nowhere are removed.
2. **Validated over home-made.** Where a measure exists (PHQ-9, GAD-7), use
   it. Do not invent scores.
3. **Safety first, always visible.** Any sign of risk shows the Tele-MANAS
   help card (14416), whatever else is on screen.
4. **Explain every insight.** Each pattern or warning says why, in plain
   words, with how much data it is based on.
5. **Small, not more.** One step a day, one check-in a day. The app should take
   minutes, not hours.
6. **The user owns the data.** Everything is in their account, exportable and
   erasable. No ads, no selling data, no audio kept by default.
7. **Honest about being software.** Irene is always presented as an AI.

## 3. Irene, the companion

The AI companion inside MindMate is called **Irene** (Greek for "peace").
MindMate is the app; Irene is the one you talk to.

- **Voice of the text:** warm, short, plain. Asks one question at a time.
  Uses CBT-style reflection, never lectures, never diagnoses.
- **Crisis card:** it is always separate from Irene and is never styled as
  part of her.
- **Always shown:** "Irene is an AI, not a person" in onboarding and on the
  chat screen.
- **Knows the user's context:** with the user's permission, Irene can see the
  recent pattern (mood trend, sleep, latest screening band, what has helped)
  so replies are relevant. The user can turn this off.
- **Voice (after v1):** talk to Irene by voice in English and Hindi. Speech is
  turned into text on the way in; audio is not stored. The help card stays on
  screen during voice.
- **Name check before release:** search "Irene" on the Play Store and the
  Indian trademark registry. Other wellbeing apps use the name, so the
  character name is kept in one place in the code and can change.

## 4. Version 1 features

### 4.1 Daily check-in (about 15 seconds)

- Four taps: mood (1 to 5), energy (1 to 5), sleep hours (asked once, in the
  morning) and optional tags (work, family, exams, health, friends, money) or
  a short note.
- One check-in per day, any time. The separate night check-in and picture
  survey are removed.
- **Gives something back right away:** a one-line mirror, for example "Third
  short-sleep day this week. On those days your mood is about 1 point lower."
  Before there is enough data: "5 more check-ins until your first pattern."
- Saved to `users/{uid}/checkins/{YYYY-MM-DD}` (rules already exist).

### 4.2 Screenings: PHQ-9 and GAD-7

- Replace the 63 home-made mood questions completely.
- PHQ-9 (low mood, 9 questions) and GAD-7 (anxiety, 7 questions), both about
  the last 2 weeks. Public domain; the scoring engine is in
  `packages/mindmate_core`.
- Offered every 2 weeks, one at a time, skippable.
- Result: the band in plain words (never a diagnosis), a trend line, and one
  next step. Option to save it as part of a report for a counsellor.
- **Safety:** any answer other than "Not at all" on PHQ-9 question 9 shows the
  help card, whatever the total score.
- Saved to `users/{uid}/screenings`. A rise of 5 points or more feeds Early
  Signal.
- Hindi versions: use published translations, reviewed by a counsellor.

### 4.3 My Pattern

- One screen that shows the last 4 weeks: mood and energy trend, sleep, tags
  that go with better or worse days, and what has helped (from Today's step
  and practices, mood before and after).
- Every insight shows its sample size ("based on 12 days"). Nothing is shown
  until there is enough data.
- Uses the existing Insights engine in `mindmate_core`.

### 4.4 Early Signal

- Compares the last 7 days with the person's own 28-day baseline: mood drift,
  sudden drop, missed check-ins and a screening rise.
- Two levels: **gentle** (a kind note and a suggested step) and **suggest
  Circle** (offers to ask a trusted person to check in).
- Always explains why ("Your mood has been lower than usual for 6 of the last
  7 days").
- Uses the existing Early Signal engine. Saved to `users/{uid}/signals`.

### 4.5 Check on me (Trusted Circle)

- The user adds one to three trusted people (name and phone).
- When Early Signal suggests it, or whenever the user wants, one tap sends a
  pre-written message from the user's own phone (SMS or WhatsApp), for
  example "Hey, I'm having a rough week. Could you call me when you're free?"
- MindMate never contacts anyone on its own and never shares data with the
  Circle. The user sends every message.
- Saved to `users/{uid}/circle`.

### 4.6 Today's step (replaces tasks and daily priority)

- One small step per day, not a list. Suggested from today's check-in (a
  10-minute walk, text one friend, 3 minutes of breathing) or written by the
  user.
- After it is done: one tap for mood after. This feeds "what helps you" in
  My Pattern.
- The task list and daily priority are removed. Their account-storage pattern
  (PR 18) is reused.
- Saved to `users/{uid}/steps`.

### 4.7 Practice library (yoga, breathing, self-care)

- Practices stored as data, not code: name in English and Hindi, goal tags
  (calm, energy, sleep, focus), duration, steps with an image each, and
  cautions.
- Starts from the owner's verified yoga steps. A certified instructor should
  sign off the cautions before release. Images are our own or openly
  licensed, checked one by one.
- v1 size: 12 to 20 practices, each with a built-in step timer. Audio guidance
  comes later.
- **Recommendations:** simple rules first (low energy → energising flow,
  anxious → breathing and grounding, poor sleep → evening wind-down). After
  enough sessions, ranked by the user's own mood before and after.
- Sessions saved to `users/{uid}/sessions`.

### 4.8 Chat with Irene

- Existing backend: Firebase token check, daily quota, phrase rules plus
  Llama Guard, Gemini with fallback, streaming.
- New: pattern context (with permission), and Irene can suggest a practice or
  a Today's step, which the user can start in one tap.

### 4.9 Journal and safety plan

- Journal stays as it is (stored in the account since PR 16).
- Safety plan: the user writes their warning signs, things that help, people
  to call and the Tele-MANAS number, reachable in two taps from anywhere.

## 5. Removed

| Removed | Why |
| --- | --- |
| Mood assessments (63 home-made questions) | Not validated; produced a false "strong resilience" result (Audit 2, N-01). Replaced by PHQ-9 and GAD-7. |
| Picture survey | Answers were never saved or used. |
| Night check-in | Answers were never saved; one daily check-in is enough. |
| Task list and daily priority | A to-do list is not a mental-health feature. Replaced by Today's step. |
| Quotes from the external API | Showed raw errors and added nothing (Audit 2, N-09). |

## 6. After version 1

- Voice check-in and voice chat with Irene (English, Hindi).
- Care report: a PDF the user can choose to share with a counsellor
  (screening trend, check-in summary, what helps). No share links.
- Audio guidance for practices.
- More practices and Hindi content.

## 7. How we know it works

Measured on the owner's phone and a small group of early testers:

- **Comes back:** people check in on at least 4 of 7 days in their second
  week.
- **Gets something back:** a first pattern is shown within 7 check-ins.
- **Helps:** the average mood after a practice or step is higher than before.
- **Safe:** every test phrase in `shared/safety/cases.json` and PHQ-9
  question 9 shows the help card; no screen shows a reassuring message after a
  risk answer.
- **Fast:** a check-in takes under 20 seconds.

## 8. Order of work

1. Safety fix now: help card on the risk answer in the current mood
   assessment (N-01), name crash (N-05), Undo on task delete (N-04).
2. Clean-up: empty files, permissions, quotes API (Audit 2 clean-up list).
3. Data first: real daily check-in and PHQ-9 / GAD-7, saved to the account.
4. Screen sketches approved, then the redesign: Riverpod and go_router,
   Irene, new navigation.
5. Early Signal, Check on me and My Pattern wired to real data.
6. Today's step and the practice library.
7. Chat with pattern context.
8. Release: package id, signing, target SDK 35, signed APK on GitHub
   Releases.

## 9. Limits and reviews

- MindMate is not a medical device. It does not diagnose or treat.
- Screening wording, Hindi translations and crisis copy are reviewed by a
  counsellor before release.
- Yoga cautions are reviewed by a certified instructor.
- Age 13 and over, asked at sign-up.
- In a crisis, the app always points to Tele-MANAS (14416) and emergency
  services (112).
