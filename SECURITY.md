# Security policy

MindMate is a portfolio project that handles sensitive personal data
(mood check-ins, journal pages, screening answers), so it is built to a higher
standard than a typical demo. The full design is in
[`docs/SECURITY.md`](docs/SECURITY.md).

## Reporting a vulnerability

Please **do not open a public issue** for a security problem.

Use GitHub's private report: **Security → Report a vulnerability** on this
repository. If that is unavailable, email **mindmateappsupport@gmail.com** with
"MindMate security" in the subject.

Include what you found, how to reproduce it, and what you think the impact is.
You will get a reply within a few days. This is a one-person project with no
bounty, but good reports are credited in the changelog if you want that.

## Supported version

Only the latest release receives fixes. The app checks for updates on launch.

## Out of scope

- Findings that need a rooted phone or physical access to an unlocked phone.
- Rate limits and quotas being "too low" (they are deliberate).
- The public Firebase client configuration in `google-services.json` and
  `firebase_options.dart`. It is meant to ship in the app; access is controlled
  by Firestore rules and key restrictions. See `docs/SECURITY.md`.
