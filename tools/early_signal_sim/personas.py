import random
def clamp(v): return max(1, min(5, int(round(v))))
def make(kind, seed, days=120, onset=60):
    r = random.Random(seed)
    base = r.uniform(3.0, 4.2); sd = r.uniform(0.4, 0.9); p_check = r.uniform(0.75, 0.98)
    if kind == 'irregular': p_check = r.uniform(0.35, 0.6)
    c = {}
    for d in range(days):
        if r.random() > p_check: continue
        mu = base
        if kind == 'decline' and d >= onset: mu = base - min(1.6, 0.06 * (d - onset))
        if kind == 'drop' and d >= onset: mu = base - 1.8
        if kind == 'weekly' : mu = base - (0.7 if d % 7 in (0,) else 0)
        c[d] = {'mood': clamp(r.gauss(mu, sd)), 'sleep': round(r.gauss(7, 0.8), 1)}
    return c
