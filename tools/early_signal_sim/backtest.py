import statistics as st, sys
from personas import make
from signal_ref import run_series
N=200; DAYS=120; ONSET=60
def stable_fa(kind):
    fas=[]
    for s in range(N):
        fired=[f for f in run_series(make(kind,s,DAYS),DAYS) if f[1] in('drift','drop')]
        fas.append(len(fired)/(DAYS/30))
    return st.mean(fas), sum(1 for x in fas if x>0)/N
def delay(kind):
    ds=[]; miss=0
    for s in range(N):
        fired=[t for t,k in run_series(make(kind,s+1000,DAYS,ONSET),DAYS) if k in('drift','drop') and t>=ONSET]
        if fired: ds.append(fired[0]-ONSET)
        else: miss+=1
    return (st.median(ds) if ds else None), 1-miss/N
for k in ['stable','irregular','weekly']:
    m,share=stable_fa(k); print(f'{k:10s} false alarms/month mean={m:.3f}  users_with_any={share:.0%}')
for k in ['decline','drop']:
    d,rate=delay(k); print(f'{k:10s} detected={rate:.0%} median_delay_days={d}')
