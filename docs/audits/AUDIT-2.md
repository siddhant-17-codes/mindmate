# AUDIT-2: MindMate after the fix sprint

- Date: 2026-12-10
- Based on `main` at `5f45653` (after PRs 10–18 and the history clean-up)
- Scope: the Flutter app (`lib/`, `test/`, `android/`), `packages/mindmate_core`,
  `backend/`, `firebase/`, `shared/`, CI, README.
- Method: code reading and tracing, searches, the CI results of PRs 10–18,
  and the owner's phone tests on the Redmi 10A. The Flutter and Dart tools
  are not available on the audit machine, so nothing new was run here.
- No app code was changed by this audit.

VERIFIED = seen in code, a CI run or a phone test.
SUSPECTED = inferred from code but not observed running.

## Summary

1. The fix sprint worked. Of Audit 1's 57 findings, **29 are closed**
   (fixed or no longer applicable) and 1 is half closed. 4 wait on the owner
   (console and machine checks), and 23 are still open. Every closed item that changes
   what users see was checked on the phone.
2. Repository is now in good shape. The git history is clean (19 MB instead
   of 568 MB, no old key, no attribution lines), and the archive is private.
   There are 142 Dart tests, up from 28, plus 106 backend and rules tests.
   All four CI jobs pass.
3. **New top risk (Critical): the mood assessment can hide suicidal answers.**
   Its depression questions include "Do you feel like life is not worth
   living?", but the answer only lowers a total. Someone who answers
   "Always" to that question and "Never" to the rest scores 24 and is told
   **"Your mood shows strong resilience!"**. No help card is shown, and
   nothing is saved. The validated PHQ-9 and GAD-7 engine in
   `mindmate_core`, which has a proper item-9 safety rule, is not used by
   the app at all. (N-01, N-02)
4. Release blockers are unchanged: the package id is `com.example.mindmate`,
   builds are debug-signed, and targetSdk is 33. (F-01, F-02)
5. Dead code is the main code-health problem. 2,940 of 10,707 lines in `lib/`
   are comments or blank, and 8 files contain no live code at all (the old
   Specialist feature and an empty chat-controller stub). (G-03, N-07)
6. Three working parts of the app never reach a person's account:
   - the onboarding survey answers,
   - the night check-in,
   - the Early Signal and Insights engines (tested in `mindmate_core`, but
     unused by the app).

   That matters for an interview: the README and CV should describe what
   runs, not what is tested in a package. (N-03)
7. Recommended order: fix N-01 and N-02 first (safety, small). Then remove the
   dead code (G-03, N-07), since it's a quick win before the redesign. Then
   do the redesign, which closes most remaining UI items. Release work
   (F-01, F-02) comes last.

## New findings (from this audit)

| ID | Sev | Area | Evidence | V/S | Impact on users | Recommended fix | Effort |
|---|---|---|---|---|---|---|---|
| N-01 | **Critical** | Safety | `mood_question_bank.dart` depression set includes "Do you feel like life is not worth living?". `mood_assessment_screen.dart:29` scores `3 - answerIndex` per question and sums. `mood_assessment_result_screen.dart:131-141`: ≥24 → "Your mood shows strong resilience!". 8 × "Never" (24) + "Always" on that item (0) = 24 | VERIFIED (code + arithmetic) | A person who says life isn't worth living is told they're resilient, and gets no help card | Treat that question as a safety item: any answer other than "Never" shows the `HelpCard` (Tele-MANAS) on the result screen, whatever the total. Add a test | S |
| N-02 | High | Safety / product | The app's mood assessments are home-made questions with made-up bands. `packages/mindmate_core/lib/src/screening.dart` implements PHQ-9 and GAD-7 with published scoring and severity, but no file in `lib/` imports it | VERIFIED | Scores mean nothing clinically; the tested engine is wasted | Replace the depression and anxiety assessments with PHQ-9 / GAD-7 from the core, save results to `users/{uid}/screenings` (rules already exist), show help on severe results or any item-9 answer | M |
| N-03 | Medium | Product | Survey answers and night check-in answers are only used to advance a progress counter (`survey_controller.dart:60-85`); nothing is stored. `early_signal.dart` and `insights.dart` are not used by `lib/` | VERIFIED | People answer questions that go nowhere; the "insights" story isn't real yet | Save check-ins to `users/{uid}/checkins` (rules exist), then show Early Signal / Insights on Home. Until then, say "planned" in the README | M |
| N-04 | Medium | UX | Tasks: swipe deletes immediately with no Undo (`task_list.dart`, `Dismissible` → `tasks.removeAt(index)`); Journal has Undo | VERIFIED | An accidental swipe loses a task for good | Snackbar with Undo, like the journal | S |
| N-05 | Medium | Crash | `home_page.dart:490` returns `fullName.split(' ')[0]`; line 525 then uses `name[0]`. A stored name of `""` or `" Ravi"` gives `""` → RangeError in the header (this is Audit 1's B-06, still open) | VERIFIED (code) | Home crashes for that user | Trim, and fall back to "Buddy" when empty | S |
| N-06 | Low | Rules | Planner rule checks only `items[0] is map` and the list size; it doesn't check each task's fields | VERIFIED | A modified client could store odd data in its *own* planner (no other user is affected) | Acceptable for now; revisit if tasks become shared | — |
| N-07 | Low | Code health | 8 files with no live code: `specialist_binding.dart`, `specialist_controller.dart`, `specialist_model.dart`, `specialist_api_service.dart`, `specialist_page.dart`, `single_specialist_page.dart`, `night_checkin_controller.dart`, and `lib/screens/controllers/chat_controller.dart` (one line: `// TODO Implement this library.`) | VERIFIED | Confusing for anyone reading the repo | Delete them (part of G-03) | S |
| N-08 | Low | Release | The main `AndroidManifest.xml` does not declare `INTERNET`; only the debug and profile manifests do. Firebase libraries normally merge it in | SUSPECTED | If no library adds it, a release build has no network | Declare it explicitly in `src/main` | S |
| N-09 | Low | UX | The quotes request at launch shows a raw "Server responded: 429: Too Many Requests" snackbar on failure (`quote_api_service.dart:12-16`), and runs for signed-out users too (Audit 1's A-07) | VERIFIED | A confusing error on Home when the free quotes API rate-limits | Fail silently; load lazily | S |
| N-10 | Low | CI | The new public repo has the workflow file, but Actions may need enabling once (it's a new repo). Analyze still allows warnings, and only a debug APK is built (F-05) | SUSPECTED (Actions state not visible from here) | PRs on the new repo might run no checks | Owner opens the Actions tab once; later make warnings fatal and add a release build | S |

## Audit 1 items: status now

Closed by PRs 10–18, by Audit 1 itself, or by the history clean-up (29):

| ID | Was | How it closed |
|---|---|---|
| A-01, A-11, D-02, A-10 | 567 MiB of third-party audio; licence risk | Audio and its screens removed (#10); `assets/` is 6.7 MB. Sounds screen shows a "being rebuilt" note |
| A-02, A-03, A-08 | Huge image decodes; repeated profile reads | Fixed in Audit 1 |
| A-04 | Chat slow, no timing | Timing added end to end (Worker `Server-Timing` + `timing` event, app `MM_TIMING`); phone test showed normal reply times. The reply check placement is E-04 below |
| B-01, B-02, B-03 | Stuck spinners and double errors on sign-up / Google / reset | `createAccount` returns success; try/finally; loader closed by route pop (#13) — phone-tested |
| B-04 | Raw `e.toString()` in snackbars | `friendlyError()` everywhere in auth and profile code (only N-09's quotes text remains) |
| B-05, C-05, E-01, F-07, F-10, G-02 | — | Fixed in Audit 1 |
| B-07 | Journal lost on restart, shared between accounts | Journal in `users/{uid}/journal` (#16) — phone-tested across reinstall |
| B-13 | Task list replaced its Rx list | Controller rewritten (#14, #17, #18) |
| C-01 | Unverified email reached the app | Router gate (`landingFor`), Worker 403 `email_not_verified`, skip arrow removed (#12) — phone-tested |
| C-02 | Priority prompt for signed-out users | Signed-in check (#14) |
| C-03 | Google account not signed out | `GoogleSignIn().signOut()` in `logOut` |
| C-04 | Tasks/priority shared between accounts | Per-account (#14), then moved into the account (#18) — phone-tested |
| D-01 | YouTube key in public history | History rewritten; old repo private. Deleting the key in Google Cloud is still recommended (owner) |
| D-04 | Android auto-backup | `allowBackup=false` + backup rules (#15) |
| D-05 | Export to clipboard | Save to phone / Share file (#15) — phone-tested |
| E-02 | Crisis turns sent to Gemini as history | `redactHistory` in the Worker, tested |
| E-03 | Negation hid a later crisis phrase | Span-scoped negation; the case is in `shared/safety/cases.json` for both Dart and TS |

Half closed (1):

| ID | Done | Left |
|---|---|---|
| E-05 | Journal is checked on save and shows the help card (#16) | Mood results — now N-01 / N-02 |

Waiting on the owner (4):

| ID | What to check |
|---|---|
| D-03 | Restrict the Firebase API keys per app in Google Cloud; consider App Check |
| D-07 | Whether old `journalEntries` / `name` collections exist in the Firestore console; delete if so |
| F-03, F-04 | Local machine: `JAVA_HOME` path and free space on C: |

Still open (23):

| ID | Sev | Item | When |
|---|---|---|---|
| F-01 | High | Package id `com.example.mindmate`, debug signing | Release step |
| F-02 | High | targetSdk 33 (Play needs 35+; Android 15 forces edge-to-edge) | Release step, after the redesign |
| E-04 | Medium | Reply is checked only after it fully streamed (shown, then retracted if unsafe) | Decide: keep (fast, rare retract) or check in chunks |
| D-08 | Low | Gemini: no explicit thinking setting (`gemini.ts:51`); model ids unverified | Small backend PR |
| A-05, A-09, B-11 | Medium/Low | `SizeConfig` (`MediaQuery.of`, sign error in padding) in 27 files; greeting `FutureBuilder` in `build` | Redesign |
| A-06 | Medium | Splash waits for a server read of the profile | Redesign (router) |
| A-07 | Medium | Eager controllers; quotes at launch (see N-09) | Small PR or redesign |
| B-06 | Medium | Name crash on Home (see N-05) | Small PR |
| B-08, B-09, B-10, C-06 | Low | Unchecked `Get.arguments`; services navigate; discarded `MaterialPageRoute`; Google sign-up routes twice | Redesign (go_router) |
| B-12 | Low | Profile greeting/photo for anonymous users | Redesign |
| D-06 | Low | `users/{uid}` profile accepts any fields (≤40) | When the profile model settles |
| F-05, F-06, F-08, F-09 | Medium/Low | CI strictness; `firebase/` dev-dependency audit; duplicate Kotlin plugin declaration; `logoIcon.png` case in `pubspec.yaml` | Tidy-up PR |
| G-01 | Medium | No tests for onboarding/sign-up controllers or screens | Alongside the redesign |
| G-03 | Medium | 2,940 dead lines; 8 empty files (N-07) | Next small PR |
| H-01 | Medium | GetX navigation in services, 58 navigation calls | Redesign |

## Navigation (routing bugs only, as agreed)

The full navigation redesign waits for the new UI. Routing bugs found now:

- **Fixed in the sprint:** unverified email bypass, priority prompt when
  signed out, stuck loaders on auth errors.
- **Still present, all low impact:**
  - Google sign-up routes twice (the auth listener plus an explicit
    `routeSignedInUser()`), which can flicker.
  - Three routes cast `Get.arguments` without checks (`routes.dart:132,
    144-145, 156-157`) and would crash if opened without arguments. Nothing
    in the app opens them that way today.
  - Onboarding services push `/survey-intro` themselves.

  All three disappear with go_router, so they're left for the redesign.

## Proposed order

1. **Safety PR (small):**
   - N-01: help card on the life-not-worth-living answer, with a test.
   - N-05: fix the name crash.
   - N-04: task Undo.
2. **Clean-up PR:**
   - G-03 / N-07: delete dead files and commented-out copies.
   - N-08: declare `INTERNET`.
   - N-09: quiet quotes.
   - F-08, F-09: Kotlin plugin and icon path.
3. **Screenings PR:** N-02 / N-03. Use PHQ-9 and GAD-7 from the core, save
   screenings and check-ins, and update the README to match.
4. **Redesign** (sketches first, Riverpod + go_router): closes the A, B and
   C items marked "Redesign" and H-01.
5. **Release:** F-01, F-02, signed APK on GitHub Releases, then CV and
   portfolio.

Items for the owner, any time: enable Actions on the new repo (N-10), delete
the old YouTube key, restrict the Firebase keys (D-03), check for legacy
collections (D-07), and delete `D:\mindmate` after a restart.

## Could not verify

- Release-build behaviour, including N-08: no release build was made.
- Whether GitHub Actions runs on the new repo (the Actions API isn't
  reachable from the audit machine).
- Google Cloud / Firebase console state (D-03, D-07, the old key).
- Real chat latency numbers after the timing work: the phone test said
  replies felt normal, but no `MM_TIMING` lines were collected.
