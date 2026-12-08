"""Reference implementation of Early Signal (ported 1:1 to Dart)."""
import math

BASELINE_DAYS = 28      # window for "your normal"
RECENT_DAYS = 7         # window being judged
MIN_BASELINE = 10       # check-ins needed before any signal
MIN_RECENT = 4
SPREAD_FLOOR = 0.8
LOW_Z = -1.0
DRIFT_LOW_DAYS = 4
EWMA_ALPHA = 0.3
DRIFT_EWMA_Z = -1.0
DROP_Z = -2.5
MISSED_RUN = 3
MISSED_HABIT = 0.7
SLEEP_DROP_H = 1.5
RISE_POINTS = 5
COOLDOWN_DAYS = 5
CONFIRM_DAYS = 2   # drift must hold on consecutive evaluations

def median(xs):
    s = sorted(xs); n = len(s)
    if n == 0: return None
    return s[n//2] if n % 2 else (s[n//2-1] + s[n//2]) / 2

def mad_spread(xs, med):
    m = median([abs(x - med) for x in xs])
    return max(1.4826 * m, SPREAD_FLOOR)

def evaluate(checkins, today, screenings=(), last_signal_days=None):
    """checkins: dict day_index -> dict(mood, sleep or None). today: int day index.
    Returns dict(state, signals=[(kind, level, reasons)])"""
    base = [checkins[d] for d in range(today - RECENT_DAYS - BASELINE_DAYS + 1, today - RECENT_DAYS + 1) if d in checkins]
    recent_days = [d for d in range(today - RECENT_DAYS + 1, today + 1) if d in checkins]
    recent = [checkins[d] for d in recent_days]
    if len(base) < MIN_BASELINE:
        return {'state': 'learning', 'signals': []}
    med = median([c['mood'] for c in base]); spread = mad_spread([c['mood'] for c in base], med)
    out = []
    reasons = []
    # drift
    if len(recent) >= MIN_RECENT:
        z = [(c['mood'] - med) / spread for c in recent]
        low = sum(1 for v in z if v <= LOW_Z)
        e = None
        for c in recent:
            e = c['mood'] if e is None else EWMA_ALPHA * c['mood'] + (1 - EWMA_ALPHA) * e
        ez = (e - med) / spread
        if low >= DRIFT_LOW_DAYS and ez <= DRIFT_EWMA_Z:
            out.append(('drift', low, ez))
    # drop: last 3 check-ins
    last3 = [checkins[d]['mood'] for d in range(today - 2, today + 1) if d in checkins]
    if len(last3) == 3 and (sum(last3) / 3 - med) / spread <= DROP_Z:
        out.append(('drop', None, None))
    # missed
    habit = len(base) / BASELINE_DAYS
    run = 0
    for d in range(today, today - RECENT_DAYS, -1):
        if d in checkins: break
        run += 1
    if habit >= MISSED_HABIT and run >= MISSED_RUN:
        out.append(('missed', run, None))
    # screening rise
    if len(screenings) >= 2 and screenings[-1] - screenings[-2] >= RISE_POINTS:
        out.append(('screening_rise', None, None))
    return {'state': 'ready', 'median': med, 'spread': spread, 'signals': out}

def drift_confirmed(checkins, today, screenings=()):
    """Drift counts only if it also held yesterday (CONFIRM_DAYS=2)."""
    for back in range(CONFIRM_DAYS):
        kinds = [k for k, *_ in evaluate(checkins, today - back, screenings)['signals']]
        if 'drift' not in kinds: return False
    return True

def run_series(checkins, days, cooldown=COOLDOWN_DAYS):
    """Simulate the app evaluating once per day. Returns list of (day, kind)."""
    fired = []; last = {}
    for t in range(days):
        r = evaluate(checkins, t)
        for kind, *_ in r['signals']:
            if kind == 'drift' and not drift_confirmed(checkins, t): continue
            if t - last.get(kind, -999) >= cooldown:
                fired.append((t, kind)); last[kind] = t
    return fired
