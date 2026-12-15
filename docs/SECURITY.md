# Security design

What is protected, from whom, and how. Every control below exists in the code
or the CI configuration in this repository.

## What needs protecting

| Asset | Why it matters |
| --- | --- |
| Check-ins, journal, screening answers, safety plan | Private mental-health data of people as young as 13 |
| Circle (people to reach in a hard moment) | Names and phone numbers of third parties |
| The AI key and the Worker's quota | Abuse would cost money or lock out real users |
| The release signing key | Whoever has it can ship an update that Android accepts as MindMate |

## Threats and controls

```mermaid
flowchart LR
  subgraph T["Threat"]
    t1["Someone reads another person's data"]
    t2["Someone abuses the AI endpoint"]
    t3["A fake APK pretends to be MindMate"]
    t4["A secret leaks from the repository"]
    t5["Bad advice in a crisis"]
    t6["Data is intercepted on the network"]
  end
  subgraph C["Control"]
    c1["Firestore rules: owner only,<br/>shape and size checked,<br/>emulator-tested in CI"]
    c2["Firebase token required, email verified,<br/>per-user daily quotas,<br/>circuit breaker per provider"]
    c3["One release key, CI-only builds,<br/>checksums and provenance,<br/>update check reads the release"]
    c4["Secret scan on full history,<br/>nothing sensitive in repo,<br/>public Firebase config allow-listed by exact path"]
    c5["Crisis never reaches a model,<br/>fixed reviewed reply and Tele-MANAS,<br/>reply check and retract"]
    c6["HTTPS only, no cleartext,<br/>system certificates only"]
  end
  t1 --> c1
  t2 --> c2
  t3 --> c3
  t4 --> c4
  t5 --> c5
  t6 --> c6
```

### 1. Data isolation (Firestore rules)
- Every personal document sits under `users/{uid}`. Read, create, update and
  delete are allowed only when `request.auth.uid == uid`.
- Rules validate shape: allowed fields, types, value ranges and maximum sizes.
  A modified client cannot store arbitrary junk.
- Screenings and chat messages cannot be updated after they are written.
- `shareLinks` is denied entirely (reserved, not used).
- The user document is capped at 40 fields.
- A Node test suite runs these rules against the Firestore emulator on every
  pull request (own data allowed; other users, signed-out callers, oversize
  documents and forbidden edits denied).

### 2. The AI endpoint
- `POST /v1/chat` requires a Firebase ID token. The Worker verifies signature,
  issuer and audience against Google's public keys and refuses unverified
  email accounts.
- Daily quotas per person and per reply tier, counted exactly in a Durable
  Object. Limits live in `backend/wrangler.toml`.
- A circuit breaker skips a provider whose project-wide quota is spent.
- A scheduled workflow checks every six hours that `/health` answers and that
  `/v1/chat` refuses an unauthenticated caller.
- Request bodies are capped at 64 KB before anything else runs.

### 3. Safety of what the AI says
- Safety rules run on the phone **and** the Worker, from the same JSON, in
  English, Hindi and Hinglish. Everyday idioms ("this exam is killing me") are
  removed before matching; a negated phrase lowers a crisis match to elevated.
- Llama Guard 3 runs on the server as a second layer.
- A crisis message never reaches a language model. It gets a fixed, reviewed
  reply and a card with Tele-MANAS 14416.
- The finished reply is checked again; an unsafe reply is retracted and
  replaced with a steady reply.
- These are safeguards, not guarantees. The app is not a medical device and
  says so.

### 4. The app on the phone
- HTTPS only (`usesCleartextTraffic=false`, a network security config that
  trusts system certificates only).
- `allowBackup=false`, so personal data is not copied into Android backups.
- Release builds use R8 shrinking and obfuscation; Dart symbols are published
  with each release for crash reports.
- Permissions are minimal: internet, notifications (opt-in reminders), wake
  lock and boot-completed (to restore scheduled reminders).
- Account export and account erase are built in and tested.

### 5. Supply chain and secrets
- CodeQL scans the Worker, its tests and the workflows. A secret scanner
  (gitleaks) scans the **full git history** on every pull request and weekly.
- Dependabot proposes dependency updates. The lock file must be up to date
  for CI to pass.
- Releases are built only by the release workflow, only from a tag on `main`,
  and refuse to publish a debug-signed APK. They include SHA-256 sums and
  GitHub build provenance.
- The signing key is stored as encrypted repository secrets and as an offline
  backup; neither is in the repository.
- `main` is protected: a pull request and four passing checks are required,
  with no force-push and no deletion.

### About the Firebase API key in the repository
The files `android/app/google-services.json` and `lib/firebase_options.dart`
contain a Firebase **client** key. This key only identifies the app to
Firebase and ships inside every APK by design. It does not grant data access;
the Firestore rules and the key's restrictions in Google Cloud do. The secret
scanner is told to skip exactly those two files (`.gitleaks.toml`) and nothing
else, with the reason written next to the exception.

## Known limits (honest list)
- Phrase rules cannot catch every way a person might express distress.
- Steady-mode replies have not been reviewed by a clinician.
- Free-tier services can change their limits or terms.
- No third-party penetration test has been done. `docs/audits/` holds the
  two self-audits and what was fixed.
