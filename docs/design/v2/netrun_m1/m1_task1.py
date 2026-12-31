"""M1 task 1: GDD 2.10 table under E12 (adopted rule), with jack out (X4 = X6 = 9). python m1_task1.py [NRUNS]"""
import sys, json, statistics as stt
import m1_core as C
N = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
out = {}
for pol in ('look', 'greedy', 'novice'):
    pl = C.pools_for(pol); d = {}
    d['n'] = {k: len(v) for k, v in pl.items()}
    pc = {k: round(100 * stt.mean(v) / 30, 1) for k, v in pl.items()}
    d['pct'] = pc
    d['normal'] = round(pc['N'] / 3 + 2 * pc['N-'] / 3, 1)
    d['die_at'] = {hp: round(100 * sum(1 for x in pl['R'] if x >= hp) / len(pl['R'])) for hp in (9, 15, 24)}
    for name, jack in (('nojack', None), ('jack', (9, 9))):
        R = C.runs(pol, pl, jack, N); s = C.summ(R); s['ci_surv'], s['ci_clear'] = C.boot(pol, jack)
        d[name] = s; print(pol, name, s, flush=True)
    out[pol] = d
json.dump(out, open('task1.json', 'w'), indent=1)
