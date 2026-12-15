# Releasing

A release is a tag. Nothing is built or signed on a laptop.

## Steps
1. Branch, change, open a pull request. CI must be green.
2. Update `pubspec.yaml` (`version: X.Y.Z+N`), `lib/app/app_info.dart`
   (`appVersion`) and add a `## [X.Y.Z]` section to `CHANGELOG.md`.
3. Merge to `main`.
4. Tag the merge commit and push the tag:
   ```bash
   git checkout main && git pull
   git tag vX.Y.Z origin/main
   git push origin vX.Y.Z
   ```
5. The **Release** workflow runs by itself.

## What the Release workflow does
```mermaid
flowchart TD
  A["Tag vX.Y.Z pushed"] --> B["Is the tag on main?"]
  B --> C["Does the tag match pubspec?"]
  C --> D["Analyze and test"]
  D --> E["Restore signing key from repository secrets"]
  E --> F["Build: one APK per CPU type + universal APK<br/>R8 shrink, obfuscation, Dart symbols"]
  F --> G["Refuse if the APK is debug-signed"]
  G --> H["SHA-256 sums + build provenance attestation"]
  H --> I["Publish GitHub Release<br/>notes from CHANGELOG"]
```

## Verify a release
```bash
sha256sum -c SHA256SUMS.txt
gh attestation verify MindMate-X.Y.Z-arm64-v8a.apk --repo siddhant-17-codes/mindmate
apksigner verify --print-certs MindMate-X.Y.Z-arm64-v8a.apk
```
The signing certificate fingerprint is the same for every release; a different
one means the file did not come from this project.

## Versioning
- `X.Y.Z` is the visible version; `+N` is a build number. Android's version
  code is derived per CPU type (for example 2003 for 1.0.2+3 arm64).
- Patch: fixes. Minor: features. Major: breaking changes to stored data.

## Signing key
- Stored as encrypted repository secrets and as an offline backup held by the
  owner. It is never committed. Losing it means users must reinstall under a
  new key, so the backup matters.

## Backend and rules are separate
Releasing the app does not deploy the Worker or the Firestore rules. Those are
deployed deliberately by the owner:
```bash
cd backend && npx wrangler deploy
cd firebase && firebase deploy --only firestore:rules
```
