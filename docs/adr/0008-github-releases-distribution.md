# 0008. Distribute signed APKs through GitHub Releases

**Status:** accepted for now

## Context
No Play Store listing yet. People still need a trustworthy way to install.

## Decision
Every release is built by CI from a tag on `main`, signed with one release key,
and published as a GitHub Release with per-architecture APKs, a universal APK,
SHA-256 sums and build provenance. A download page links to the latest release.
The app checks the latest release on launch and offers an update.

## Why
- Reproducible: nobody builds a release on a laptop.
- Verifiable: checksums and provenance let a careful user check the file.
- Free, and the signing key never leaves GitHub secrets and the owner's backup.

## Given up
- Android shows "install unknown apps" and a Play Protect scan prompt. The
  install guide explains both.
- No automatic background updates.
