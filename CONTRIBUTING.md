# Contributing

MindMate is a one-person portfolio project, but it is built the way a team
project would be. These are the rules it follows.

## Set up
You need Flutter 3.29 (Dart 3.7), the Android SDK, and JDK 17 or 21. For the
Worker: Node 22. For the Firestore rules tests: Java 21 (the emulator).

```bash
flutter pub get
flutter run
```

## Test everything
```bash
make test
```
or each part on its own, see [docs/TESTING.md](docs/TESTING.md). CI runs the
same things, and a pull request cannot merge until the four required checks
pass.

## Branches and pull requests
- Never commit to `main`. Branch, open a pull request, wait for green checks.
- One purpose per pull request. Say what changed and why in plain words.
- Releases are tags on `main`; see [docs/RELEASING.md](docs/RELEASING.md).

## Commits
- Plain messages: what changed and why. No generated attribution lines.
- Do not commit secrets. The release signing key, passwords, `.env` files and
  service account files never go in the repository. A secret scan runs on every
  pull request.

## Code style
- `dart format` and `dart analyze --fatal-infos` must pass for
  `packages/mindmate_core`. `flutter analyze` for the app.
- New domain logic goes in `packages/mindmate_core` with tests, not in a
  widget. Anything external (clock, storage, network) is passed in, never
  reached for.
- Safety phrases and steady replies live in `shared/` and change on both sides
  at once; both test suites must pass.
- Words in the app are written for the person using it: plain, kind, no jargon.
  The name, logo and icon never change on hover or in different places.

## Safety changes need extra care
A change to `shared/safety/phrases.json`, the crisis reply or the reply check
must add a case to `shared/safety/cases.json`, and says in the pull request
what it protects against. The failure that matters is the missed crisis.

## Reporting a security problem
Not as a public issue. See [SECURITY.md](SECURITY.md).
