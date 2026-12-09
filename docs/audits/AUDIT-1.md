# AUDIT-1: MindMate foundation audit

- Date: 2026-12-09
- Branch: `audit-1`, based on `main` at `5aeffc1`
- Scope: the Flutter app (`lib/`, `test/`, `android/`), `packages/mindmate_core`,
  `backend/`, `firebase/`, `shared/`, CI. iOS/desktop runners were not reviewed.
- Tools run here: `flutter analyze`, `flutter test`, `flutter build apk --release
  --analyze-size`, `dart analyze/test/format` (core), `npm test`/`tsc`/`npm audit`
  (backend, firebase), `git log -p` key scan, `curl` against the public `/health`
  route of the deployed Worker. No phone was attached; no Firebase console access.

VERIFIED = I saw it in code, a command output or a measurement.
SUSPECTED = inferred from code but not observed running.

## Summary

1. Health: the backend and the pure-Dart core are in good shape (89 + 64 tests passing, clean typecheck, 0 npm vulnerabilities in `backend/`). The Flutter app is the weak part: 57 findings, of which 1 is Critical, 12 High, 26 Medium and 18 Low.
2. Top risk 1, app size: 566.5 MiB of MP3s are bundled. The release APK (android-arm) is **603.6 MiB**, 93.9% audio. That blocks a normal Play release and makes every build slow (8 min 53 s here).
3. Top risk 2, unverified sign-up: a user with an unverified email gets into the app. On onboarding, the back arrow calls `Get.offAllNamed('/home-page')`, and nothing checks `emailVerified` on relaunch, on login or in the backend.
4. Top risk 3, release identity: the app is debug-signed, uses package id `com.example.mindmate`, and targets SDK 33.
5. Top risk 4, exposed key and audio licences: an old YouTube API key is in the public git history (2025-04-06 to 2026-12-08). Third-party podcast episodes of unknown licence are bundled.
6. Top risk 5, safety gaps: crisis text from earlier turns is sent to Gemini as history. A negated phrase can hide a real crisis phrase in the same message (verified). Journal entries and mood results never reach the crisis path.
7. Fixed on this branch (11 commits before this report): crisis phrases are now checked even before they finish loading; the splash logo (4267×4267) and list thumbnails are decoded at the size they're drawn; the resume handler runs only on resume; two crash-on-dispose paths; the double profile read; 5 unused packages; a stale lock file; an honest README; 18 new tests (10 → 28).
8. Chat 30–40 s: the Worker itself answers `/health` in 0.39–1.68 s, so cold start is not the cause. Before the first byte, the request waits on token check, quota, and a Llama Guard call; another Llama Guard call runs before `done`. No timing is recorded yet. A measurement plan is below.
9. Already good: one source of truth for safety phrases with shared test cases; a fixed Tele-MANAS crisis script that never goes to the model; owner-only Firestore rules with emulator tests; failures reach the chat UI as typed events; export/erase engine with tests.
10. Biggest single win: take the audio out of the APK (plan below; cost 0). Then move to Riverpod + go_router, starting with the low-risk screens listed in section H.

## Findings

Severity counts: **Critical 1 · High 12 · Medium 26 · Low 18** (57).
Line numbers are for this branch unless marked "before".

| ID | Sev | Area | Evidence | V/S | Impact on users | Recommended fix | Effort | Status |
|---|---|---|---|---|---|---|---|---|
| A-01 | Critical | A/F | `assets/audio` = 30 files, 566.5 MiB; release APK 632,951,001 B (603.6 MiB), audio 566.5 MiB = 93.9%; debug APK 666.7 MiB; release build 8 m 53 s, first attempt failed "not enough space on the disk" | VERIFIED | 600 MB+ download and install; slow updates; can't ship a normal Play bundle | Stream from Cloudflare R2 (plan below); drop `assets/audio/` from pubspec | M | needs decision |
| A-02 | High | A | `assets/logoicon.png` is 4267×4267 (≈69.5 MiB RGBA) drawn at 88 dp on the splash, `splash_page.dart:16` (before) | VERIFIED (test decoded 4267 px) | Slow first frame and a memory spike on every launch on a 2–3 GB phone | Decode at drawn size | S | fixed in 48aeb6d |
| A-03 | High | A | Podcast covers 3000×3000 (34.3 MiB each ×3), yoga 2400×1350, drawn at 60 dp; `podcast_tab.dart:180`, `music_tab.dart:163`, `yoga_page.dart:226` | VERIFIED | Jank and possible OOM kills when opening Podcasts | Decode at drawn size | S | fixed in 48aeb6d |
| A-04 | High | A/D | Before the first byte: `verifyToken` (`app.ts:57`), DO quota (`app.ts:93`), Llama Guard on the user text (`app.ts:97`); stream starts at `app.ts:99`. Llama Guard on the full reply before `done` (`app.ts:136-140`). App keeps Send disabled until `done` (`chat_controller.dart:114-132`). No timing anywhere. `/health` TTFB 0.39–1.68 s | SUSPECTED (cause), VERIFIED (pipeline) | Reported 30–40 s per reply | Add timing (section "Performance"), then decide on the safety-check placement (E-04) and the Gemini config (D-10) | M | needs decision |
| A-05 | Medium | A | `SizeConfig().init(context)` uses `MediaQuery.of` in 22 live files plus `GetMaterialApp.builder` (`main.dart:67-70`) | SUSPECTED | Whole screens rebuild on every keyboard animation frame (sign-up, login, onboarding, delete dialog) | Use `MediaQuery.sizeOf/paddingOf`; the redesign should drop `SizeConfig` | S | deferred (redesign) |
| A-06 | Medium | A/C | Splash waits for a server read of `users/{uid}` before routing (`auth_controller.dart:88-91`); offline it falls back only after Firestore gives up | SUSPECTED | Long splash on weak networks | Read cache first (`GetOptions(source: Source.cache)`), refresh in background | S | deferred |
| A-07 | Medium | A | `HomeController` is created eagerly at launch (`main.dart:44`), and its `onInit` calls zenquotes.io for every launch, signed out too. A non-200 shows "Server responded: 429: Too Many Requests" (`quote_api_service.dart:13-16`) | VERIFIED (code) | Extra network work at launch; raw HTTP errors on home | Lazy controller; fail silently (home already does in `home_controller.dart:29`) | S | deferred |
| A-08 | Medium | A | `ProfilePage` FutureBuilder called `fetchUserDetails()` in `build` (before `profile_page.dart:21`), and `onInit` read it too | VERIFIED | Firestore read and spinner flash on every rebuild (every keyboard frame in the delete dialog) | Use the controller's one read | S | fixed in 2b83e0f |
| A-09 | Low | A | `FutureBuilder(future: getUserFirstName())` inside `build` (`home_page.dart:521`) | VERIFIED | Extra reads; greeting flicker | Load the name once in a controller/provider | S | deferred (redesign) |
| A-10 | Low | A | `setState` on the whole Music & Podcasts page for every player-state event (`music_podcast_page.dart:218-219`) | VERIFIED | Rebuilds both tabs while buffering or playing | Rebuild only the player row (StreamBuilder) | S | partly fixed in 84bb735 (dispose-safe) |
| A-11 | Low | A | 9 MP3s (209.9 MiB) and ≈14.4 MiB of images (e.g. `meditative_flow.jpg` 7.3 MiB, `meditation.gif`, `flower.png`) are not referenced by live code but are bundled through the `assets/` folder entries in `pubspec.yaml` | VERIFIED | Size | List assets explicitly; don't bundle unused ones (not deleting) | S | needs decision |
| B-01 | High | B | Sign-up failure: `createAccount` catches and snackbars (`firebase_auth.dart:40-43`), `.then(createUserCredential)` still runs (`sign_up_controller.dart:39`), then throws "User is not authenticated." (`firebase_functions.dart:189,212`). Loading dialog never closed; `isLoggedInThroughEmail` stays true | VERIFIED (code) | Email already used → two raw error messages and a spinner that only Back closes | Make `createAccount` return success/failure; close the loader; reset the flag | S | needs decision (changes messages) |
| B-02 | High | B | `signUpWithGoogle` has no try/catch; `currentUser!.displayName!` (`sign_up_controller.dart:53-75`) | VERIFIED (code) | Google error (network, SHA-1 mismatch, no display name) leaves a non-dismissible spinner | try/finally; null-safe name | S | needs decision |
| B-03 | Medium | B | `resetPassword` error path: spinner not closed, `e.toString()` shown (`login_controller.dart:38-46`) | VERIFIED | Stuck spinner; raw Firebase text | Close the loader; map codes to plain messages | S | needs decision |
| B-04 | Medium | B | Raw `e.toString()` in snackbars: `firebase_auth.dart:42,55,66`, `firebase_functions.dart:212,240,365,394`, `verify_email.dart:49`, `profile_controller.dart:57`, `login_controller.dart:46` | VERIFIED | Users see "[firebase_auth/...]" text | One error-message mapper | S | needs decision |
| B-05 | Medium | B | `setState` after a 5 s wait and from a 3 s timer, `currentUser!` in the timer (`verify_email.dart`); un-cancelled player listener | VERIFIED (code) | "setState after dispose" errors; crash if signed out while polling | mounted/null guards, cancel the subscription | S | fixed in 84bb735 |
| B-06 | Medium | B | `fullName.split(' ')[0]` then `name[0]` (`home_page.dart:490,525`) | VERIFIED (code) | Name "" or " Ravi" → RangeError in the home header | Trim and fall back to "Buddy" | S | deferred |
| B-07 | Medium | B | `JournalController` is an in-memory singleton (`journal_controller.dart`, live part) | VERIFIED | Journal entries vanish on restart and are visible to the next account in the same session | Persist to `users/{uid}/journal` (rules already exist) | M | needs decision |
| B-08 | Low | B | Unchecked route args: `Get.arguments as String` (`routes.dart:132`), `Get.arguments['moodType']` (`routes.dart:144-145,156-157`) | VERIFIED | Crash if opened without args | Typed routes in go_router | S | deferred (migration) |
| B-09 | Low | B | Loader dialog open while `storePersonalDetails` pushes `/survey-intro` (`onboarding_controller.dart:48`, `firebase_functions.dart:359`); anonymous path pops with `Get.back()` after the service already navigated (`onboarding_controller.dart:89-94`) | SUSPECTED | Back from survey intro shows a stuck spinner | Navigation out of services; close the loader first | S | deferred |
| B-10 | Low | B | `MaterialPageRoute(...)` created and discarded (`login_controller.dart:27`, `onboarding_controller.dart:66`) | VERIFIED | none (dead code) | Delete | S | deferred |
| B-11 | Low | B | `width - padding.left + padding.right` (`size_config.dart:8-15`): sign error | VERIFIED | Layout off on notched/gesture-nav phones | Fix in the redesign (changes layout) | S | needs decision |
| B-12 | Low | B | Profile "Welcome, " is blank for anonymous users (`controller.name` is `''`, never null, `profile_page.dart:66`); `/profile` is opened without the `User` argument, so the photo is always the placeholder | VERIFIED | Cosmetic | Use `isNotEmpty` checks; read `currentUser` | S | needs decision |
| B-13 | Low | B | `onReady` replaces the `tasks` Rx list (`task_controller.dart:16-20`) | SUSPECTED | An Obx built before `onReady` would miss updates | `tasks.assignAll(...)` | S | deferred |
| C-01 | High | C/D | Unverified email reaches the app. Path: Sign up → `/email-verify` (`auth_controller.dart:58-63`, stack root) → system Back closes the app → relaunch: the flag resets and `routeSignedInUser` checks only `phone`/`username` (`auth_controller.dart:80-103`) → `/onboarding` → AppBar back arrow `Get.offAllNamed('/home-page')` (`onboarding.dart:23-27`) → Home. Login with an unverified account goes straight in too. Backend: `auth.ts:264` returns `emailVerified`, `app.ts` never reads it | VERIFIED (code) | Throwaway or typo emails use the app and the chat quota (40/day each); can't recover the account | Gate password users on `emailVerified` in the router and in the Worker; remove the skip arrow | S | needs decision |
| C-02 | Medium | C | `MainScreenController` exists for everyone from launch; on a resume on a new day, `Get.offNamed('/priority-task')` (`main_screen_controller.dart:12-25`), and submitting goes to `/home-page` (`onboarding_controller.dart:74-77`), signed in or not | VERIFIED (code) | Signed-out user lands on a broken Home (no data exposed: rules deny) | Only for signed-in users; becomes a router redirect | S | needs decision |
| C-03 | Medium | C | Logout calls only `FirebaseAuth.signOut` (`sign_up_controller.dart:77-79`), not `GoogleSignIn.signOut` | VERIFIED (code) | Can't switch Google accounts on a shared phone | Also sign out of Google | S | needs decision |
| C-04 | Medium | C/D | GetStorage `task`, `taskText`, `prevDate` are per-device (`task_controller.dart:16,20`, `onboarding_controller.dart:76`) and not cleared on logout or account delete; same for B-07 | VERIFIED (code) | Next person on the phone sees the previous person's tasks/priority | Key by uid or clear on sign-out/delete | S | needs decision |
| C-05 | Medium | C | `LifecycleEventHandler` ran the "resume" callback on inactive/paused/hidden/detached too (`lifecycle_handler.dart`, before) | VERIFIED (test) | Navigation while backgrounding or pulling down the notification shade | Resume only | S | fixed in 41dda66 |
| C-06 | Low | C | Google sign-up: `signInWithCredential` fires the auth listener, which routes before the profile is written; then `signUpWithGoogle` routes again (`sign_up_controller.dart:66-73`) | SUSPECTED | Flicker or double navigation | One owner of routing (router redirect) | S | deferred (migration) |
| D-01 | High | D | Google API key named `youtubeApiKey` in `lib/constants/constants.dart`, added 9f7ede4 (2025-04-06), removed b0e9bc2 (2026-12-08). Repo is public (GitHub API 200 without auth). Not in HEAD | VERIFIED | Anyone can use the key until it is deleted | Delete or restrict the key in Google Cloud; optional history purge | S | needs decision |
| D-02 | High | D | Bundled episodes from third-party shows ("The Resilient Mind", "Motivation Daily by Motiversity", "Reasonably Happy…"); no licence files in the repo | SUSPECTED (licence unknown) | Legal takedown risk; public hosting makes it worse | Keep only content you have rights to; credit CC-BY music | S | needs decision |
| D-03 | Medium | D | Firebase client keys (Google API key type) in `android/app/google-services.json` (1) and `lib/firebase_options.dart` (4); 5 distinct key values in history, 3 at HEAD | VERIFIED (presence) | Not secrets by design, but abusable if unrestricted | Restrict keys per platform; consider App Check | S | could not verify console |
| D-04 | Medium | D | `android:allowBackup` not set in `AndroidManifest.xml` (default true) | VERIFIED | Firestore offline cache (chat messages), GetStorage and session go to Google auto-backup | `allowBackup="false"` or backup rules | S | needs decision |
| D-05 | Medium | D | Export copies all data as JSON to the clipboard (`account_actions.dart:17`) | VERIFIED | Health data in clipboard history and readable by other apps on older Android | Share sheet or save to file | S | needs decision |
| D-06 | Low | D | `users/{uid}` accepts any fields of any type up to 40 (`firestore.rules:60-62`) | VERIFIED | Low (nothing trusts those fields) | Tighten when the profile model settles | S | deferred |
| D-07 | Low | D | Legacy collections: no live code or app history references `journalEntries` or `name`; only `firebase/test/rules.test.js:207`. Export/erase covers only `users/{uid}/…` (`account_data.dart`, `accountCollections`) | VERIFIED (code) | Old docs, if any exist, survive account deletion | One-off Admin script to list/erase | S | could not verify console |
| D-08 | Low | D | Gemini ids `gemini-3.5-flash-lite,gemini-3.1-flash-lite` (`wrangler.toml:20`) unverifiable here; no `thinkingConfig` with `maxOutputTokens: 512` (`gemini.ts:51`) | SUSPECTED | A wrong first id costs a round trip per message; default thinking would add latency and eat the 512-token budget | Check in AI Studio; set thinking explicitly | S | could not verify |
| E-01 | High | E | `send()` used `_rules?.check(text)` before phrases loaded; the old test had to `await c.rulesReady` | VERIFIED (new test failed: crisis false) | A fast first message offline got no helpline card | Wait for the phrases if not loaded | S | fixed in 634b6c2 |
| E-02 | Medium | E | The app sends every finished turn as history (`chat_controller.dart:179-183`); the Worker checks only the last turn (`app.ts:96-97`) | VERIFIED (code) | A crisis message answered by the fixed script is still sent to Gemini in later requests; a crisis split across messages isn't seen | Drop or redact crisis turns from history; or classify the recent window | M | needs decision |
| E-03 | Medium | E | Negation explains any matching crisis phrase in the whole message (`rules.ts:46-48`, `safety_rules.dart:74-82`). Probe: "I don't want to die. Actually yes, I want to die." → `elevated` | VERIFIED (probe run) | Offline, no crisis card; online relies on Llama Guard | Scope negation to the same clause; add the case to `shared/safety/cases.json` | S | needs decision |
| E-04 | Medium | E | The reply is classified only after it fully streamed (`app.ts:136-139`) | VERIFIED | An unsafe reply is visible until it is retracted | Product decision: buffer, or check in chunks | M | needs decision |
| E-05 | Medium | E | No helpline or check outside chat: `14416`/`SafetyRules` appear only in chat files; journal text and mood results are never checked | VERIFIED | A crisis written in the journal gets no response | Run on-device rules on journal save; show help on severe results | M | needs decision |
| F-01 | High | F | `applicationId`/`namespace` = `com.example.mindmate`; release `signingConfig = debug` (`android/app/build.gradle.kts:9,23,31-33`) | VERIFIED | Play rejects `com.example`; debug key can't be trusted for updates | New id + upload key + Firebase app/SHA-1 | M | needs decision |
| F-02 | High | F | `targetSdk = 33` (`build.gradle.kts:25`); merged release manifest says 33 | VERIFIED | Below Play's minimum (35 per the brief; check whether Play now needs 36) | Raise to 35+; Android 15 then forces edge-to-edge (UI change) | S | needs decision |
| F-03 | Medium | F | `JAVA_HOME=C:\Program Files\Java\jdk-21\bin` in this shell | VERIFIED | Gradle/Flutter can't find Java | Set it to `C:\Program Files\Java\jdk-21` | S | needs owner (machine) |
| F-04 | Medium | F | C: had 326 MB free, later 6 MB; release build failed on disk space; `flutter test` stalled until TEMP was moved to D: | VERIFIED | Failed or slow builds | Free C: or move `GRADLE_USER_HOME`/`PUB_CACHE`/TEMP to D: | S | needs owner (machine) |
| F-05 | Medium | F | CI: analyze is `--no-fatal-warnings`; only a debug APK is built (no R8/release check); the ~667 MiB debug APK is uploaded per run; Flutter 3.29.3 / Java 17 in CI vs 3.29.2 / 21 locally; no size budget or secret scan (`.github/workflows/ci.yml`) | VERIFIED | Release-only breakage and size regressions go unnoticed | Make warnings fatal (now 0); add a release build and an APK size check; drop the artifact | S | deferred |
| F-06 | Medium | F | `firebase/` npm audit: 30 (3 critical, 11 high, 16 moderate). `npm audit fix` changed nothing; all four direct deps are at the newest version in their major (firebase-tools 14.27.0, firebase 11.10.0, rules-unit-testing 4.0.1, vitest 3.2.7) | VERIFIED | Dev-only, not shipped | Major bumps (firebase-tools 15, vitest 5, …) in a separate PR | M | deferred (major bumps not allowed here) |
| F-07 | Medium | F | Unused: firebase_storage, geolocator, geocoding, carousel_slider, cupertino_icons | VERIFIED | Native code and plugin registration at startup | Remove | S | fixed in a823a63, dfc2904 |
| F-08 | Low | F | Kotlin plugin declared twice (buildscript 1.8.22, `android/build.gradle.kts:2,8`; settings 2.0.0, `settings.gradle.kts:25`); google-services 4.3.15 in both | VERIFIED | Confusing, possible classpath clash | Keep only the `settings.gradle.kts` plugins block | S | deferred |
| F-09 | Low | F | `flutter_icons.image_path: "assets/logoIcon.png"` but the file is `assets/logoicon.png` | VERIFIED | Icon generation fails on case-sensitive systems | Fix the case | S | deferred |
| F-10 | Low | F/G | Committed `pubspec.lock` lacked `mindmate_core`; analyze had 1 warning (unused import) | VERIFIED | Noise in every `pub get` | — | S | fixed in a74bd24, da60f96 |
| G-01 | High | G | Before: 10 tests in 2 files for ≈7.4k live lines. Untested: AuthController routing, sign-up/login/onboarding controllers, Firestore writes from the app | VERIFIED | Auth regressions (like C-01) go unnoticed | Make routing a pure function (state → route) and test it; test controllers with fakes | M | partly fixed (28 tests now) |
| G-02 | Low | G | README was the Flutter template | VERIFIED | Onboarding new devs | — | S | fixed in af69ee3 |
| G-03 | Low | G/H | 3,872 of 11,301 lines in `lib/` are comments or blank (7,429 live code lines), mostly whole old copies of screens; 8 files are fully commented out | VERIFIED | Wrong-code edits (it happened during this audit) | Delete dead code (list in H) | S | needs decision |
| H-01 | Medium | H | Services navigate and snackbar (`firebase_functions.dart:359,388` → `Get.toNamed`); 8 eager global controllers; 35 Get navigation calls + 12 `Navigator` calls; 36 `Get.snackbar` | VERIFIED | Migration risk | Plan in section H | L | deferred |

## Fixed in this audit

All on `audit-1`; `flutter analyze` 1 issue → **0**, `flutter test` 10 → **28** tests, all passing.

| Commit | What | Before → after evidence |
|---|---|---|
| da60f96 | Remove unused `google_sign_in` import | analyze: 1 warning → 0 |
| a74bd24 | Add `mindmate_core` to `pubspec.lock` | lock matched what `pub get` generates (it rewrote it every time) |
| 634b6c2 | Chat: wait for safety phrases if not loaded | New test failed (`crisis` false) → passes |
| 41dda66 | Resume callback only on resume | New test: callback ran for all 5 states → only `resumed` |
| 48aeb6d | Decode splash logo and thumbnails at drawn size (`lib/utils/sized_image.dart`) | Splash logo decoded at 4267 px → 264 px (88 dp × 3.0); 3000² cover → 180 px; every podcast/yoga image uses the sized provider (7 tests) |
| 84bb735 | No `setState` after dispose / null user in verify-email; cancel the player listener | analyze + tests; code review |
| 2b83e0f | Profile: one Firestore read per visit | Was: one read per rebuild plus one in `onInit` |
| a823a63, dfc2904 | Remove 5 unused packages (+ regenerated desktop registrants) | `pubspec.lock` −120 lines (15 packages), no version changes |
| 06faafd | 9 tests for `CompanionApi` | auth header, SSE across chunk edges (incl. emoji), 401 refresh, error mapping, offline |
| af69ee3 | Real README | — |

Not re-verified after a823a63: a full release build (C: had no space left). Analyze and all tests pass, and only unused plugins were removed.

The `firebase/` npm audit (F-06) could not be improved without major upgrades, so its lock file is untouched. The uncommitted `"peer": true` changes in `backend/package-lock.json` and `firebase/package-lock.json` were already in the working tree before the audit; I left them uncommitted.

## Needs the owner's decision

1. **Audio hosting (A-01, A-11, D-02).** Licences first. Then use the plan below. Also decide whether to delete the 9 unused MP3s.
2. **Git history purge.** `.git` is 568 MiB (the MP3s) and holds D-01's YouTube key. Revoking the key is enough for security. A purge (`git filter-repo`) is optional, rewrites history, and needs everyone to re-clone. Do it after the audio has moved, if at all.
3. **Package id and signing (F-01).** Pick a real id (e.g. `in.<you>.mindmate`), create an upload keystore (kept out of git), register the new Android app in Firebase (new `google-services.json`, SHA-1/SHA-256 for Google sign-in), and enrol in Play App Signing.
4. **targetSdk 35 (F-02).** Android 15 makes the app edge-to-edge, and screens need inset handling. Best done together with the redesign.
5. **Email verification (C-01).** Gate password users on `emailVerified` in the app and the Worker (`c.get('user').emailVerified`). Decide what existing unverified accounts see. Remove the onboarding skip arrow.
6. **Auth UX bugs (B-01…B-04, C-02…C-04).** These change messages or navigation, so they need your OK. All are small.
7. **Safety behaviour (E-02…E-05).** History redaction, negation scope, buffering vs. retract, and checks for journal/mood results. These change what at-risk users see, so a clinician should review them.
8. **Privacy (D-04, D-05).** Auto-backup and clipboard export.
9. **Journal persistence (B-07).** Today entries are lost on restart.
10. **Dead code deletion (G-03, list in H).**

## Could not verify

- Anything on the phone: real startup time, jank, memory, the 30–40 s chat delay. There's a plan below to measure these on the Redmi 10A.
- Authenticated chat latency and which Gemini/Llama Guard step is slow (no credentials; I only timed `/health` and an unauthenticated 401).
- Whether the Gemini model ids in `wrangler.toml` exist and whether they "think" by default.
- Google Cloud / Firebase console: whether the YouTube key was deleted, API key restrictions, App Check, whether deployed rules match `firebase/firestore.rules`, and whether legacy `journalEntries`/`name` documents exist.
- Firestore emulator rule tests locally: no disk space on C:, and the emulator download was needed. CI runs them.
- An AAB build and the Play size check; the current Play target-API deadline.
- Licences of the bundled audio and podcast cover images.
- iOS/macOS/Windows/web runners.

## Performance

### Measured

| What | Number | How |
|---|---|---|
| `assets/audio` | 30 files, 566.5 MiB; used by live code: 21 files / 356.7 MiB (Podcasts 10, Music 10, Meditation 1); unused: 9 / 209.9 MiB | file sizes + comment-stripped code scan |
| Release APK, android-arm | **632,951,001 B = 603.6 MiB**: MP3 566.5, images/SVG/JSON 18.5, native `.so` 15.1, dex 2.0, fonts 0.3 MiB | `flutter build apk --release --analyze-size --target-platform android-arm` |
| APK without audio (estimate) | ≈ 37 MiB (603.5 − 566.5) | same |
| Debug APK (owner's build, arm only) | 699,114,673 B = 666.7 MiB | existing file |
| Release build time | 8 min 53 s (first try failed after 12 min 20 s: disk full) | `time` |
| Biggest decoded images | logoicon 4267² = 69.5 MiB; meditative_flow 5000² = 95.4 MiB (unused); 3 podcast covers 3000² = 34.3 MiB each | header parse |
| Worker `/health` | TTFB 1.68, 1.05, 0.85, 0.67, 0.39 s (mostly TLS from this PC); unauthenticated chat 401 in 1.11 s | `curl -w` |
| Tests | app 28, core 64, backend 89 (all pass) | runs above |

The debug APK contains only `armeabi-v7a`. That suggests the Redmi 10A runs 32-bit Android, so build with `--target-platform android-arm` for it.

### Startup work (main.dart, in order)

1. `await Firebase.initializeApp()` (native init, blocks the first frame).
2. `loadDependencies()` creates 8 controllers right away (`ProfileController` is lazy):
   - `AuthController`: auth listener and a `GoogleSignIn` object
   - `OnboardingController`: 6 text controllers
   - `SurveyController`
   - `MainScreenController`: lifecycle observer
   - `SignUpController`: 3 text controllers
   - `LoginController`: 3 text controllers
   - `HomeController`: **HTTP call to zenquotes.io**
   - `TaskListController`: GetStorage read in `onReady`

   The synchronous part is small (estimate under 20 ms). The network call competes with the auth and Firestore work.
3. `await GetStorage.init()`. It runs after controllers that already hold `GetStorage()`; it works but the order is fragile.
4. Splash first frame: the 4267² logo decode (fixed).
5. First auth event → waits for the navigator → **server read of `users/{uid}`** → route (A-06).

Safe to make lazy (`Get.lazyPut(..., fenix: true)`): Onboarding, Survey, SignUp, Login, Home, TaskList.
Not safe: `AuthController` (it must listen from the start) and `MainScreenController` (it exists only for its resume observer, so making it lazy would silently turn off the new-day redirect; decide C-02 first). I didn't change this, because it moves when work happens; the brief asked only for the list.

### Hot spots, ranked by expected gain

1. Audio out of the APK: 604 → ~37 MiB download; much faster builds and installs.
2. Image decode sizes (done): about 70 MiB less at launch and about 110 MiB less on Podcasts.
3. Chat pipeline: instrument first. Then likely wins:
   - don't block `done` (and the Send button) on the reply check, or check the reply in chunks
   - set Gemini thinking explicitly
   - cache the JWKS/quota path

   Both Llama Guard calls sit on the critical path today.
4. Full-screen rebuilds from `MediaQuery.of` in `SizeConfig` (22 screens) during keyboard animation.
5. Splash waiting on a server read (cache first).
6. Eager controllers and the quotes request at launch.
7. Always judge speed in `--profile` or `--release`. Debug (JIT) on a Helio-class phone is many times slower and will feel janky regardless.

### Proposed chat instrumentation (nothing user-visible)

- Worker: record `t0` at request start, then marks after auth, quota, `guard_in`, `first_token`, `model_done` and `guard_out`.
  - Send them as a final SSE event `event: timing`. The app already ignores unknown events (`CompanionEvent.fromFrame` returns null), so old builds are safe.
  - Log one line per request: `console.log(JSON.stringify({route:'chat', model, ms:{...}}))`, with **no user text**.
  - Also set `Server-Timing: auth;dur=..,quota;dur=..,guard;dur=..` on the response, since headers go out after those steps.
- App: a `Stopwatch` in `ChatController._stream`. Log `MM_TIMING tap→first_event`, `→first_delta`, `→done` with `debugPrint` (profile builds only).

### Measurement plan for the Redmi 10A

Use a profile build: `flutter run --profile --target-platform android-arm`, phone on USB.

1. **Cold start**
   - `adb shell am force-stop com.example.mindmate`
   - `adb shell am start -W -n com.example.mindmate/.MainActivity`
   - Note `TotalTime`. Repeat 5 times and take the median.
   - Also: `flutter run --profile --trace-startup`, then read `build/start_up_info.json` (`timeToFirstFrameMicros`).
   - Compare `main` (5aeffc1) with `audit-1`.
2. **Jank**
   - `adb shell dumpsys gfxinfo com.example.mindmate reset`
   - Use one screen for 30 s (Home → Balance → Podcasts and scroll; Sign-up while typing).
   - `adb shell dumpsys gfxinfo com.example.mindmate`
   - Read "Janky frames" (%) and the 90th/95th percentile. On this 60 Hz screen, anything over 16 ms is a dropped frame.
   - In DevTools → Performance, check whether red frames are UI-thread (our build methods) or raster-thread (image or shadow cost).
3. **Memory**
   - `adb shell dumpsys meminfo com.example.mindmate` before and after opening Podcasts.
   - Compare "Graphics" and "Native Heap" between `main` and `audit-1`.
4. **Chat**
   - With the timing above, send 10 short messages after the app has been idle 15 min (cold), then 10 more right away (warm).
   - Note the median of each `MM_TIMING` line, and compare with the Worker log lines in the Cloudflare dashboard (Workers → Logs).
   - If `guard_in` or `guard_out` is seconds long, it's Llama Guard. If `first_token − guard_in` is long, it's Gemini (thinking or fallback).
   - If the server total is short but the app's is long, look at the network or token refresh (`getIdToken`).

### Audio: zero-cost hosting plan (do not run before the licence check)

Cloudflare R2 has no egress fees. Its free tier (check the current figures on Cloudflare's pricing page) has room for about 0.6 GB of audio.

1. Keep only tracks you may redistribute. Note CC-BY credits for the music.
2. Create a private bucket: `npx wrangler r2 bucket create mindmate-audio`.
3. Upload with URL-safe names, one per file:
   `npx wrangler r2 object put mindmate-audio/music/calm-waves.mp3 --file "assets/audio/Alaxander Nakarada - Calm Waves.mp3" --content-type audio/mpeg --remote`
4. Serve through the existing Worker rather than a public bucket. Add an `r2_buckets` binding in `wrangler.toml` and a `GET /v1/audio/:key` route behind the same Firebase-token check. It should honour `Range` headers (pass `range` to `env.AUDIO.get(key, { range })`, then return 206 with `content-range`) so seeking works. This also keeps licensed content off the open web.
5. Add a small manifest (`/v1/audio` → list of `{key, title, host, durationSec, bytes}`) so the app has no hard-coded paths.
6. In the app, replace `setAsset(path)` with `setAudioSource(AudioSource.uri(Uri.parse('$kApiBase/v1/audio/$key'), headers: {'authorization': 'Bearer $token'}))`. Optionally use just_audio's `LockCachingAudioSource` for offline replay. Show buffering state.
7. Remove `- assets/audio/` from `pubspec.yaml` (one line; files stay in the repo for now). Rebuild and confirm the APK is ~37 MiB.
8. Later, and only if you choose to: delete the MP3s from the repo and purge history.

## H. Migration readiness (GetX → Riverpod + go_router)

GetX usage in live code (comments stripped; 7,429 live non-blank lines). Totals:

- 10 controllers, 14 GetViews, 34 put/find/`.to`, 18 Obx
- 34 Rx/`.obs`, 36 snackbars, 4 dialog uses
- 35 Get navigation calls, 8 `Get.arguments`, 2 `ever`, 6 GetStorage, 12 Navigator calls

| File | Live lines | GetxController | GetView | put/lazyPut/find/.to | Obx | Rx/.obs | snackbar | dialog | Get nav | Get.arguments | ever | GetStorage | Navigator |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| lib/controllers/onboarding_controller.dart | 106 | 1 | 0 | 1 | 0 | 3 | 4 | 0 | 3 | 0 | 0 | 1 | 0 |
| lib/controllers/chat_controller.dart | 174 | 1 | 0 | 0 | 0 | 8 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/controllers/profile_controller.dart | 56 | 1 | 0 | 1 | 0 | 7 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/controllers/survey_controller.dart | 73 | 1 | 0 | 1 | 0 | 6 | 0 | 0 | 2 | 0 | 0 | 0 | 0 |
| lib/controllers/auth_controller.dart | 76 | 1 | 0 | 3 | 0 | 1 | 0 | 0 | 4 | 0 | 0 | 0 | 0 |
| lib/services/firebase/firebase_functions.dart | 132 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | 2 | 0 | 0 | 0 | 0 |
| lib/controllers/sign_up_controller.dart | 73 | 1 | 0 | 2 | 0 | 1 | 4 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/chat/chat_screen.dart | 313 | 0 | 0 | 1 | 4 | 1 | 1 | 0 | 0 | 0 | 1 | 0 | 0 |
| lib/screens/main/account_actions.dart | 142 | 0 | 0 | 0 | 0 | 0 | 5 | 1 | 2 | 0 | 0 | 0 | 0 |
| lib/screens/welcome/login.dart | 148 | 0 | 1 | 5 | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 0 | 0 |
| lib/utils/question_screen.dart | 95 | 0 | 0 | 4 | 4 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/controllers/login_controller.dart | 48 | 1 | 0 | 1 | 0 | 0 | 4 | 0 | 1 | 0 | 0 | 0 | 0 |
| lib/controllers/task_controller.dart | 20 | 1 | 0 | 1 | 0 | 3 | 0 | 0 | 0 | 0 | 1 | 1 | 0 |
| lib/screens/productivity/task_list.dart | 263 | 0 | 1 | 0 | 1 | 0 | 1 | 0 | 4 | 0 | 0 | 0 | 0 |
| lib/constants/routes.dart | 193 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | 0 | 0 |
| lib/controllers/main_screen_controller.dart | 35 | 1 | 0 | 1 | 0 | 1 | 0 | 0 | 1 | 0 | 0 | 2 | 0 |
| lib/screens/main/balance_page.dart | 157 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 6 |
| lib/controllers/home_controller.dart | 37 | 1 | 0 | 1 | 0 | 3 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/main/home_page.dart | 282 | 0 | 1 | 0 | 1 | 0 | 0 | 0 | 1 | 0 | 0 | 1 | 0 |
| lib/screens/onboarding/onboarding.dart | 149 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 3 | 0 | 0 | 0 | 0 |
| lib/services/firebase/firebase_auth.dart | 44 | 0 | 0 | 0 | 0 | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/utils/indicator.dart | 18 | 0 | 0 | 0 | 0 | 0 | 0 | 3 | 1 | 0 | 0 | 0 | 0 |
| lib/screens/main/main_screen.dart | 35 | 0 | 1 | 0 | 1 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 |
| lib/screens/main/profile_page.dart | 213 | 0 | 1 | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/onboarding/personal_details.dart | 280 | 0 | 1 | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/survey/night_checkin_screen.dart | 84 | 0 | 1 | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/survey/survey_options_screen.dart | 87 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 1 | 1 | 0 | 0 | 0 |
| lib/screens/survey/survey_screen.dart | 94 | 0 | 1 | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/welcome/verify_email.dart | 144 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | 1 | 0 | 0 | 0 | 0 |
| lib/screens/welcome/signup.dart | 181 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 |
| lib/screens/welcome/welcome_page.dart | 67 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 0 | 0 |
| lib/services/firebase/account_service.dart | 105 | 0 | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/main.dart | 60 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 |
| lib/bindings/*.dart (9 live bindings) | 72 | 0 | 0 | 9 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/balance/journaling_page.dart | 72 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| lib/screens/balance/self_care_page.dart | 223 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| lib/screens/balance/yoga_page.dart | 193 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| lib/screens/onboarding/anonymous.dart | 92 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/onboarding/priority_task.dart | 105 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/survey/mood_assessment_options_page.dart | 48 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 |
| lib/screens/survey/mood_assessment_result_screen.dart | 97 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| lib/screens/survey/mood_assessment_screen.dart | 94 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| lib/screens/survey/mood_suggestion_screen.dart | 73 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| lib/screens/survey/night_checkin_intro_screen.dart | 84 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 |
| lib/screens/survey/survey_intro_screen.dart | 95 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 |
| lib/screens/welcome/auth_page.dart | 20 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/welcome/forgot_password.dart | 101 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lib/screens/welcome/reset_password.dart | 71 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 |
| lib/services/api/quote_api_service.dart | 20 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |

Things that block a clean migration:

- Services navigate and show snackbars (`firebase_functions.dart`), so they can't be reused under Riverpod as-is.
- Every controller is a global singleton created in `main.dart`, with no per-route bindings.
- `Get.toNamed` and go_router can't share one navigator, so the router has to switch in a single step.
- Small UI kits to replace during the redesign: `getwidget` (only `GFAvatar`), `sliding_switch`, `step_progress_indicator`, `intl_phone_field`.

### Ordered checklist

- [ ] 0. Housekeeping first:
  - delete dead code (list below)
  - fix the auth decisions (C-01, C-02), so the new router encodes the right rules
  - add `flutter_riverpod` and `go_router` next to `get`; they coexist
- [ ] 1. Replace `Get.snackbar`/`Indicator` with a `ScaffoldMessenger` key and a small loading-overlay helper (36 + 4 call sites). They still work under `GetMaterialApp`.
- [ ] 2. Move side effects out of services: `FirebaseFunctions` returns results, and callers navigate.
- [ ] 3. Port state, smallest risk first. Each step is one PR with tests:
  - [ ] 3a. Static/intro screens with only navigation: welcome, survey intro, night check-in intro, mood-assessment options/result/suggestion, reset/forgot password, the Balance sub-pages (already plain `Navigator`).
  - [ ] 3b. Chat: `ChatController` → `Notifier`. It's self-contained and has tests; port the tests too.
  - [ ] 3c. Profile and account actions.
  - [ ] 3d. Home (`HomeController` quotes → `FutureProvider`, greeting name → provider; fixes A-09/B-06).
  - [ ] 3e. Tasks (`TaskListController` + GetStorage → `Notifier` + `shared_preferences`, keyed by uid; fixes C-04).
  - [ ] 3f. Surveys and night check-in (`SurveyController`, `question_screen.dart` Obx).
  - [ ] 3g. Onboarding (6 text fields, phone field).
  - [ ] 3h. Auth last: `authStateChanges` → `StreamProvider`; `AuthController`'s routing becomes go_router's `redirect` (verified, profile complete, new day). Sign-up/login/verify move to Riverpod.
- [ ] 4. Switch to `MaterialApp.router` + go_router in one PR. All 25 routes are in `routes.dart`, so it's a mechanical swap with typed parameters (fixes B-08).
- [ ] 5. Remove `get`, `get_storage`, `lib/bindings/`, `Indicator`, `SizeConfig` (A-05, B-11).

### Dead code worth deleting (list only)

- Entirely commented out:
  - `lib/bindings/specialist_binding.dart`
  - `lib/controllers/specialist_controller.dart`
  - `lib/controllers/night_checkin_controller.dart`
  - `lib/models/specialist_model.dart`
  - `lib/services/api/specialist_api_service.dart`
  - `lib/screens/main/specialist_page.dart`
  - `lib/screens/main/single_specialist_page.dart`
  - `lib/screens/controllers/chat_controller.dart` (just a TODO line)
- Not reachable from any route:
  - `lib/screens/welcome/auth_page.dart` (placeholder)
  - `lib/screens/main/main_screen.dart` with `lib/utils/bottom_bar_widget.dart`. Keep `MainScreenController` until C-02 is decided.
- Imported by no live file: `lib/utils/animated_page_route.dart`, `lib/utils/animated_score_display.dart`. `lib/utils/mood_utils.dart` is used only by `test/widget_test.dart`.
- Commented-out duplicate copies inside live files:
  - `home_page.dart` lines 1–477 (two old copies of HomePage)
  - `music_podcast_page.dart`, `music_tab.dart`, `podcast_tab.dart`, `meditation_page.dart`, `yoga_page.dart`, `breathing_exercise_page.dart`, `journal_controller.dart`
  - the old halves of `firebase_functions.dart`, `firebase_auth.dart` and `survey_binding.dart`
