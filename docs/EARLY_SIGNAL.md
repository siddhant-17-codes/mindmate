# Early Signal: a deep dive

Early Signal is the part of MindMate that notices a change before the person
does. This document explains it from the first idea to the last line of code,
with a worked example you can reproduce.

**Contents**

1. [The idea](#1-the-idea)
2. [Inputs and outputs](#2-inputs-and-outputs)
3. [Step 1: your normal](#3-step-1-your-normal)
4. [Step 2: the four signals](#4-step-2-the-four-signals)
5. [Step 3: staying quiet when it should](#5-step-3-staying-quiet-when-it-should)
6. [A worked example](#6-a-worked-example)
7. [How the numbers were chosen](#7-how-the-numbers-were-chosen)
8. [One engine, two languages](#8-one-engine-two-languages)
9. [What the person sees](#9-what-the-person-sees)
10. [Limitations and what a larger system would add](#10-limitations-and-what-a-larger-system-would-add)
11. [Glossary](#11-glossary)
12. [Try it yourself](#try-it-yourself)

---

## 1. The idea

Most people who are slowly getting worse do not notice the slope. Every day
feels like "a bit off", and the weeks add up. A friend who saw you every day
would say "you have seemed low lately". Early Signal does that, and only that.

Three rules shaped it:

1. **Compare a person with themselves.** A "3" is a normal day for one person
   and a bad week for another. The baseline is your own recent history.
2. **Always explain.** Every signal carries the numbers behind it. If the app
   cannot say why, it does not say anything.
3. **Prefer silence to a false alarm.** An app that cries wolf teaches people
   to ignore it, and can frighten someone for no reason.

It is not a diagnosis, and it is never presented as one.

## 2. Inputs and outputs

| Input | Meaning |
| --- | --- |
| `checkins` | A map of day number to mood (1 to 5). Days without a check-in are simply absent. |
| `today` | The day number being judged |
| `screeningScores` | PHQ-9 totals so far, oldest first (optional) |

| Output | Meaning |
| --- | --- |
| `learning` | Not enough history yet. No signal can fire. |
| `ready` + your median and spread | Enough history. Zero or more signals, each with its kind, level, plain-language reason and numbers. |

The function is pure: no clock, no storage, no network. The app passes "today"
in, which is what makes it testable at exact instants.

## 3. Step 1: your normal

The baseline window is the **28 days before the most recent 7**. The recent
week is deliberately excluded, otherwise a bad week would drag its own
baseline down and hide itself.

- **Your usual** is the **median** of mood in the baseline window.
- **How much you vary** is the **MAD** (median absolute deviation) of the same
  numbers, multiplied by 1.4826 so it is comparable to a standard deviation,
  and never smaller than **0.8**.

Why median and MAD rather than mean and standard deviation? One terrible day
(or one great one) moves a mean and inflates a standard deviation, which makes
the app less sensitive exactly when it should be careful. Median and MAD barely
move.

Why a floor of 0.8? Someone who answers "4" every day has a MAD of 0, so any
"3" would look infinitely unusual. The floor says: on a 1 to 5 scale, a
difference smaller than about one point is not a signal.

A **z-score** in this document means `(mood - median) / spread`: how many
"spreads" away from your usual a day is.

## 4. Step 2: the four signals

| Signal | Rule | In plain words |
| --- | --- | --- |
| **Drift** | In the last 7 days, at least 4 check-ins have z of -1.0 or lower, **and** the EWMA of the last 7 moods has z of -1.0 or lower | "Most of this week sits below your usual, and the trend agrees." |
| **Drop** | You checked in on each of the last 3 days, and their mean has z of -2.5 or lower | "The last three days are far below your usual." |
| **Missed** | You check in on 70% or more of days (over the 28), and have now missed 3 or more days in a row | "You usually check in and have gone quiet." |
| **Screening rise** | The latest PHQ-9 is 5 or more points above the one before | "Your last questionnaire was clearly higher than the one before." |

**EWMA** (exponentially weighted moving average) with alpha 0.3 gives recent
days more weight than older ones: `e = 0.3 * today + 0.7 * e_before`. It stops
one good day in the middle of a bad week from cancelling the drift, and one
bad day at the end from creating one.

Drift needs **both** conditions. The count catches "most days are low"; the
EWMA catches "and it is low *now*". Either alone produces false alarms.

Each signal has a **level**: `gentle` (a kind note) or `suggestCircle` (a
suggestion to reach someone in your circle). A drift is `suggestCircle` when 6
or more of the 7 days are low; a screening rise is `suggestCircle` when the
latest PHQ-9 score is 15 or more. Everything else is `gentle`.

## 5. Step 3: staying quiet when it should

| Guard | Value | What it prevents |
| --- | --- | --- |
| Minimum baseline | 10 check-ins in the window | Judging someone on a handful of days |
| Minimum recent | 4 check-ins in the last 7 days | Judging a week from one or two days |
| Spread floor | 0.8 | Flagging very steady people for tiny changes |
| Confirmation | Drift must be true on **2 consecutive days** | A single bad day tipping a borderline week |
| Cooldown | 5 days per signal kind | Showing the same message every day |
| Dismiss | The person can dismiss a card | Nagging |

## 6. A worked example

Take someone who has checked in every day for five weeks. The first 28 days
(the baseline) are mostly 4s, with some 3s and 5s:

```
days 0-27 : 4 4 5 4 3 4 4 5 4 4 3 4 4 4 5 4 4 4 3 4 4 5 4 4 4 4 3 4
days 28-34: 3 2 2 3 2 2 2        <- the last 7 days
```

**Your usual.** Sorted, the 28 baseline moods have a median of **4**. Their
MAD is 0 (more than half of them are exactly 4), so the spread would be 0; the
floor lifts it to **0.8**.

**z-scores of the last 7 days:** `(mood - 4) / 0.8`

| Day | 28 | 29 | 30 | 31 | 32 | 33 | 34 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Mood | 3 | 2 | 2 | 3 | 2 | 2 | 2 |
| z | -1.25 | -2.5 | -2.5 | -1.25 | -2.5 | -2.5 | -2.5 |

**Drift check.**
- Days with z of -1.0 or lower: **7 of 7** (needs 4). Pass.
- EWMA of the week (alpha 0.3, starting from the first day): **2.221**, so its
  z is `(2.221 - 4) / 0.8 =` **-2.22** (needs -1.0 or lower). Pass.
- Held on two consecutive days? Yes (day 33 also qualifies). **Drift fires.**

**Drop check.** The last three days all have a check-in: 2, 2, 2, mean 2.0, z = **-2.5**, which
meets the threshold of -2.5. **Drop fires too** on day 34.

What the person sees on Today is one card at a time, and the cooldown stops the
same kind from repeating. The reason string reads like "Your mood
has been below your usual on 7 of your last 7 check-ins", and "See why" shows
the numbers.

Day by day, the reference engine reports:

| Day | 29 | 30 | 31 | 32 | 33 | 34 |
| --- | --- | --- | --- | --- | --- | --- |
| Signals | none | drift | drift | drift | drift | drift, drop |

Drift needs a few low days to build, so it does not fire the moment the week
turns, which is the point of the safeguards.

## 7. How the numbers were chosen

The thresholds are not guesses. `tools/early_signal_sim/` generates simulated
people of five kinds, with seeded randomness and missing days:

| Persona | What it models |
| --- | --- |
| Stable | Varies a little around a steady level |
| Weekly dip | A regular bad day each week (should *not* alarm) |
| Irregular | Checks in on some days only |
| Gradual decline | Slowly lowering mood after day 60 |
| Sudden drop | A sharp fall after day 60 |

The back-test runs the engine daily and counts false alarms for people who did
not change, and detection and delay for people who did. On the frozen set
(40 users per kind, 120 days, change at day 60):

| Measure | Result |
| --- | --- |
| False alarms, stable users | about **0.12 per month** |
| False alarms, weekly-dip users | about 0.07 per month |
| False alarms, irregular users | about 0.06 per month |
| Sudden drops detected | **100%**, median delay **4.5 days** |
| Gradual declines detected | **90%**, median delay **19 days** |

The trade-off is visible: gradual declines are slower to catch, because the
engine waits for evidence rather than reacting to a bad day. The thresholds
(`-1.0`, 4 of 7, 2 confirmation days, 5-day cooldown) were picked as the point
where false alarms stayed near one every eight months while detection stayed
high.

**What this does not prove.** These are simulated people. The thresholds have
not been validated on real clinical data, and the app does not claim that.

## 8. One engine, two languages

The reference lives in Python (`tools/early_signal_sim/signal_ref.py`) because
that is the fast place to experiment and plot. The app runs a Dart port
(`packages/mindmate_core/lib/src/early_signal.dart`), the same logic line for
line, with the same names (`baselineDays`, `lowZ`, `ewmaAlpha`, ...).

To stop the two from drifting apart:

1. `fixtures.py` freezes 200 simulated users and the exact signals the
   reference fires for each (`shared/analytics/early_signal_personas.json`,
   `early_signal_vectors.json`).
2. The Dart test suite replays every user and requires the **same signals on
   the same days**. If anyone changes a threshold on one side only, a test
   fails.

## 9. What the person sees

- On **Today**: an "Early Signal" card with a plain sentence, **See
  why** (the numbers), **Check on me** (reach someone in your circle) and a
  dismiss button.
- On **Pattern**: the recent cards, each with a short explanation of how Early
  Signal compares your last 7 days with the 4 weeks before.
- Signals are stored under `users/{uid}/signals` so the cooldown survives
  restarts, and so a signal that was already shown today is not repeated.

The wording is deliberately gentle and never names a condition: "Your mood has
been below your usual on 7 of your last 7 check-ins. It might help to let
someone you trust know."

## 10. Limitations and what a larger system would add

Honest limits:

- **Mood is one self-rated number.** It is subjective and people vary in how
  they use a 1 to 5 scale. Comparing a person to themselves reduces this, not
  removes it.
- **Not clinically validated.** See section 7.
- **Needs history.** A new user sees nothing for about two weeks.
- **People who stop opening the app** are only caught by the "missed" signal,
  and only on their next visit (there is no server watching).

What a larger system would add: an opt-in, anonymised evaluation set to tune
thresholds on real data; a sleep and energy signal (the sleep constant exists
in the reference but is not used for a signal yet); per-person tuning of the
spread floor; and clinician review of the wording.

## 11. Glossary

| Term | Meaning |
| --- | --- |
| Baseline | Your own mood history in the 28 days before the last 7 |
| Median | The middle value; not moved by one extreme day |
| MAD | Median absolute deviation: the typical distance from the median |
| Spread | `1.4826 * MAD`, at least 0.8 |
| z-score | How many spreads a day is from your median |
| EWMA | A moving average that weights recent days more |
| Drift | Most of the recent week is below your usual |
| Cooldown | Minimum days before the same kind of signal can show again |
| Persona | A simulated person used for testing |
| Fixture | A frozen set of inputs and expected outputs used to test two implementations against each other |

## Try it yourself

The reference engine needs only Python 3.

```bash
cd tools/early_signal_sim
python3 - <<'PY'
import signal_ref as s
base   = [4,4,5,4,3,4,4,5,4,4,3,4,4,4,5,4,4,4,3,4,4,5,4,4,4,4,3,4]
recent = [3,2,2,3,2,2,2]
checkins = {i: {'mood': m, 'sleep': None} for i, m in enumerate(base + recent)}
print(s.evaluate(checkins, today=34))
print(s.drift_confirmed(checkins, today=34))
PY

python3 backtest.py        # false alarms and detection on fresh simulated users
```

The Dart engine is tested with `cd packages/mindmate_core && dart test test/early_signal_test.dart`.
