# Install MindMate on Android

The easiest way is the download page: **https://siddhant-17-codes.github.io/mindmate/**
(it always offers the latest version). Or open the
[latest release](https://github.com/siddhant-17-codes/mindmate/releases/latest)
and pick a file yourself.

## Which file?

| You have | Download |
| --- | --- |
| Almost any phone made since about 2017 | `MindMate-X.Y.Z-arm64-v8a.apk` (smallest, recommended) |
| Not sure | `MindMate-X.Y.Z.apk` (universal, larger, works everywhere) |
| An older 32-bit phone | `MindMate-X.Y.Z-armeabi-v7a.apk` |
| An Android emulator on a PC | `MindMate-X.Y.Z-x86_64.apk` |

Requires Android 6.0 (API 23) or newer. MindMate is built and targeted for
Android 15 (API 35); newer Android versions run it as they run any app built
for an older target. Targeting Android 17 is planned for version 1.1.0.

## Steps

1. **Download** the file on your phone. If the browser warns that this type of
   file can harm your device, choose **Download anyway**. That warning shows for
   every `.apk`.
2. **Open** the downloaded file. Android says your browser is not allowed to
   install apps: tap **Settings**, turn on **Allow from this source**, go back.
3. Tap **Install**.
4. **Google Play Protect** may say "App scan recommended" or "Unsafe app
   blocked" because it has not seen this app before. Tap **More details** →
   **Scan app**. When the scan finishes with no problem, tap **Install**.
5. Open MindMate, create an account (verify your email) and begin.

Afterwards you can turn "Allow from this source" off again.

## Updating
MindMate checks for a newer release when it opens and offers a link. Install
the new file over the old one; your data stays in your account.

## Check that the file is genuine
```bash
# 1. the checksum, from the release's SHA256SUMS.txt
sha256sum -c SHA256SUMS.txt

# 2. the build attestation (needs the GitHub CLI)
gh attestation verify MindMate-X.Y.Z-arm64-v8a.apk --repo siddhant-17-codes/mindmate

# 3. the signing certificate (Android SDK build-tools)
apksigner verify --print-certs MindMate-X.Y.Z-arm64-v8a.apk
```
Every release is signed with the same certificate. A different fingerprint means
the file did not come from this project.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| "App not installed" over an older copy | The older copy was signed with a different key (a debug build). Uninstall it first. |
| "Install blocked" on a Xiaomi/Redmi phone | Settings → Additional settings → Developer options → turn on **Install via USB** (only needed for installs from a computer). For a downloaded file, allow your browser to install apps. |
| The link downloads a tiny file | Open the release page and pick a file ending in `.apk`. |
| Email verification link does not arrive | Check spam. Use "resend" on the verify screen. |
