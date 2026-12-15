# Decision records

Short notes on the choices that shaped MindMate: what was decided, why, and
what was given up. Each one is a real fork where another answer was possible.

| # | Decision |
| --- | --- |
| [0001](0001-flutter-riverpod-gorouter.md) | Flutter, Riverpod and go_router |
| [0002](0002-firestore-rules-not-an-api.md) | The app talks to Firestore directly; security rules are the API |
| [0003](0003-worker-for-ai-only.md) | A Cloudflare Worker only for the AI |
| [0004](0004-reply-ladder-and-steady-mode.md) | A reply ladder with a no-model "steady mode" |
| [0005](0005-early-signal-on-device.md) | Early Signal runs on the phone and compares you with yourself |
| [0006](0006-shared-json-contracts.md) | Safety and reply rules are shared JSON, not duplicated code |
| [0007](0007-free-tier-by-design.md) | Everything runs on free tiers, by design |
| [0008](0008-github-releases-distribution.md) | Distribute signed APKs through GitHub Releases |
| [0009](0009-model-as-a-replaceable-part.md) | The language model is a replaceable part |
| [0010](0010-retrieval-then-validated-action.md) | Suggestions: retrieve first, let the model point, validate after |
