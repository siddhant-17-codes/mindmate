# Early Signal simulator

Reference implementation (`signal_ref.py`) of the on-device Early Signal
detector, plus simulated users used to tune and test it.

- `personas.py`: stable, weekly-dip, irregular, gradual-decline and sudden-drop
  users with seeded randomness (1–5 mood scale, missing days).
- `backtest.py`: false alarms per month for stable users; detection rate and
  delay for declining users.
- `fixtures.py`: freezes 200 simulated users and the reference output into
  `shared/analytics/`. The Dart implementation
  (`packages/mindmate_core`) must reproduce every fired signal exactly.

```
python3 backtest.py
python3 fixtures.py && cp personas.json ../../shared/analytics/early_signal_personas.json \
  && cp vectors.json ../../shared/analytics/early_signal_vectors.json
```

Tuning result (frozen set, 40 users per kind, 120 days, change at day 60):
stable users see about 0.12 false alerts a month; sudden drops are caught
in 100% of cases (median 4.5 days); gradual declines in 90% (median 19 days).
