"""M1 task 2: tier table under E12 (greedy): T1-T4 starting deck, and the B1 typical veteran at T2-T4. python m1_task2.py [NRUNS]
Pools: T1 = m1 (greedy), T2-T4 = t/pools s2t2 s3t3 s4t4 (starting deck) and v2t2 v3t3 v4t4 (veteran). K (layer-4 Rack) plays the Elite lineup (E pool)."""
import sys, json, glob, random, statistics as stt
import m1_core as C
N = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
TP = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M1/t/pools/*.jsonl'):
    for line in open(fn):
        x = json.loads(line); TP.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']
ALL = dict(C.P); ALL.update(TP)
ROWS = [('T1 start', 'm1', 1, 30), ('T2 start', 's2t2', 2, 30), ('T3 start', 's3t3', 3, 30), ('T4 start', 's4t4', 4, 30),
        ('T2 veteran (1 chip, 1 soak, HP 31)', 'v2t2', 2, 31), ('T3 veteran (2 chips, 1 soak, HP 32)', 'v3t3', 3, 32), ('T4 veteran (3 chips, 2 soaks, HP 33)', 'v4t4', 4, 33)]
out = {}
for label, tag, tier, hp in ROWS:
    spec = {'N': tag, 'N-': tag, 'E': tag, 'K': tag + ':E', 'R': tag}
    try: pl = C.pools_for('greedy', spec, ALL)
    except KeyError as e: print('missing', label, e); continue
    C.RUNHP = hp
    d = dict(n={k: len(v) for k, v in pl.items()}, tag=tag, tier=tier, runhp=hp)
    d['N'] = round(stt.mean(pl['N']), 2); d['Nm'] = round(stt.mean(pl['N-']), 2); d['normal'] = round(d['N'] / 3 + 2 * d['Nm'] / 3, 2)
    d['normal_pct'] = round(100 * d['normal'] / 30, 1)           # of the base run HP 30 (as the GDD tier table counts pips)
    d['E'] = round(stt.mean(pl['E']), 2); d['R'] = round(stt.mean(pl['R']), 2)
    for name, jack in (('nojack', None), ('jack', (9, 9))):
        R = C.runs('greedy', pl, jack, N, ghost=False); s = C.summ(R); s['ci_surv'] = C.boot_pl(pl, jack) if hasattr(C, 'boot_pl') else None
        d[name] = s
    out[label] = d
    print(label, {k: d[k] for k in ('n', 'normal', 'normal_pct', 'E', 'R')}, 'surv', d['nojack']['survive'], d['nojack']['ci_surv'], 'jack', d['jack']['survive'], d['jack']['clear'], flush=True)
C.RUNHP = 30
json.dump(out, open('task2.json', 'w'), indent=1)
