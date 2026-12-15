# Privacy

Plain-language summary of what MindMate stores, where, and who can see it.
This is the document behind the in-app privacy screen.

## In one paragraph
MindMate keeps your check-ins, journal and results in your own account. Only
you can read them. It does not use advertising, does not sell or share data,
and does not use your writing to train anything. The AI companion sees only
what you send it in the chat, plus an optional short summary of your recent
pattern if you allow it.

## What is stored, and where

| Data | Where | Who can read it |
| --- | --- | --- |
| Account (email or Google sign-in, first name) | Firebase Authentication | You (and the project owner in the Firebase console) |
| Check-ins, screenings, signals, steps, circle, safety plan, planner | Cloud Firestore under your account | You only (enforced by security rules) |
| Journal pages | Your phone first, then your Firestore account | You only |
| Chat history with Irene | On your phone | You only |
| Settings (theme, reminders, crash-report choice) | On your phone | You only |
| Crash reports | Firebase Crashlytics | Project owner. Contains error, phone model, Android and app version. Never your name, email or writing. On by default, one switch to turn off on Me. |

## What the AI companion receives
- Your chat message and recent messages of that conversation.
- If you allow it: a few plain sentences about your last 7 days (for example
  "mood has been lower than usual"). Free-text notes and journal pages are
  **never** included.
- Messages that look like a crisis are **not sent to any AI model**.
- The AI providers (Google Gemini, Cloudflare Workers AI) process the message
  to produce a reply. MindMate does not store your chat on its servers.

## Your controls
- **Export** your data from Me.
- **Erase** your account and data from Me. The erase engine removes everything
  under your account.
- Turn off crash reports, reminders, and pattern sharing with Irene at any time.

## Age
MindMate is for people aged 13 and over.

## Not a medical service
MindMate is not a medical device and is not a substitute for a counsellor or
doctor. If you are in crisis in India, call Tele-MANAS on 14416, or local
emergency services.

## Contact
mindmateappsupport@gmail.com
