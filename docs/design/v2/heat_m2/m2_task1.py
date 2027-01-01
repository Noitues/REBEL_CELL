"""M2 task 1: Bug cards (Q2) under E12. Okay (greedy), good (lookahead-2), bad (novice) at T1 and T3 (starting deck), 0 / 1 / 2 Bugs:
pips per normal fight (Router mix 1/3 with Adjuster), Elite, final Rack, netrun survival / clear without and WITH jack out (9 / 9).
python m2_task1.py [NRUNS] -> task1.json + task1.md"""
import sys, json, math, random, statistics as stt
import m2_core as M, m1_core as C

NRUNS = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
ALL = M.ALL
NAME = C.NAME
# (policy, tier, bugs) -> pool tag per sim node ('tag[:node]')
def spec(pol, T, b):
    if T == 1 and b == 0: return C.SPEC[pol]
    tag = {'greedy': 'gb%dt%d' % (b, T), 'novice': 'nb%dt%d' % (b, T), 'look': 'lb%dt%d' % (b, T)}[pol]
    if pol == 'greedy' and T == 3 and b == 0: tag = 's3t3'
    if pol == 'look' and T == 3 and b == 0: tag = 'ls3t3'
    return M.spec_for(tag)


def pools(pol, T, b):
    sp = spec(pol, T, b); out = {}
    for sn, t in sp.items():
        tag, _, nd = t.partition(':'); nd = nd or sn
        d = ALL.get((tag, pol, nd), {})
        out[sn] = [d[s] for s in sorted(d)] if d else None
    return out


def se(v): return stt.pstdev(v) / math.sqrt(len(v)) if len(v) > 1 else 0.0


def boot(pol, pl, jack, B=20, n=300):
    vs = []
    for b in range(B):
        rb = random.Random(1000 + b); pb = {sn: [rb.choice(v) for _ in v] for sn, v in pl.items()}
        R = C.runs('novice' if pol == 'novice' else 'greedy', pb, jack, n, 5000 + b * n, ghost=False); vs.append(C.pct(R, lambda r: r['survived']))
    vs.sort(); return (vs[1], vs[-2])


out = {}
for pol in ('look', 'greedy', 'novice'):
    for T in (1, 3):
        for b in (0, 1, 2):
            pl = pools(pol, T, b)
            if pl['N'] is None or pl['N-'] is None: continue
            d = dict(n={k: (len(v) if v else 0) for k, v in pl.items()})
            d['N'] = stt.mean(pl['N']); d['Nm'] = stt.mean(pl['N-']); d['normal'] = d['N'] / 3 + 2 * d['Nm'] / 3
            d['normal_se'] = math.sqrt((se(pl['N']) / 3) ** 2 + (2 * se(pl['N-']) / 3) ** 2)
            d['normal_pct'] = 100 * d['normal'] / 30
            d['E'] = stt.mean(pl['E']) if pl['E'] else None; d['R'] = stt.mean(pl['R']) if pl['R'] else None
            d['E_se'] = se(pl['E']) if pl['E'] else None; d['R_se'] = se(pl['R']) if pl['R'] else None
            if all(pl[k] for k in ('E', 'R', 'K')):
                pc = 'novice' if pol == 'novice' else pol
                for name, jack in (('nojack', None), ('jack', (9, 9))):
                    Rr = C.runs('novice' if pol == 'novice' else 'greedy', pl, jack, NRUNS, ghost=False)
                    s = C.summ(Rr); s['ci'] = boot(pol, pl, jack); d[name] = s
            out['%s|T%d|%d' % (pol, T, b)] = d
            print(pol, T, b, d['n'], round(d['normal'], 2), d.get('nojack', {}).get('survive'), d.get('jack', {}).get('survive'), d.get('jack', {}).get('clear'), flush=True)
json.dump(out, open('task1.json', 'w'), indent=1)

w = []
w.append('| policy | tier | Bugs | normal fight pips (% of HP 30; SE) | x 0 Bugs | Elite pips | final Rack pips | survival / clear, no jack out | survival / clear, WITH jack out | pool n (N, N-, E, R) |')
w.append('|---|---|---|---|---|---|---|---|---|---|')
for pol in ('look', 'greedy', 'novice'):
    for T in (1, 3):
        base = out.get('%s|T%d|0' % (pol, T))
        for b in (0, 1, 2):
            d = out.get('%s|T%d|%d' % (pol, T, b))
            if not d: continue
            f = lambda x: '%.2f' % x if x is not None else 'n/a'
            nj = d.get('nojack'); jk = d.get('jack')
            w.append('| %s | T%d | %d | %.2f (%.1f %%; %.2f) | %s | %s | %s | %s | %s | %s |' % (
                NAME[pol], T, b, d['normal'], d['normal_pct'], d['normal_se'], ('x%.2f' % (d['normal'] / base['normal'])) if base else '', f(d['E']), f(d['R']),
                ('%.1f %% / %.1f %% (CI %g-%g)' % (nj['survive'], nj['clear'], nj['ci'][0], nj['ci'][1])) if nj else 'n/a',
                ('%.1f %% / %.1f %% (CI %g-%g)' % (jk['survive'], jk['clear'], jk['ci'][0], jk['ci'][1])) if jk else 'n/a',
                ', '.join(str(d['n'][k]) for k in ('N', 'N-', 'E', 'R'))))
open('task1.md', 'w').write('\n'.join(w) + '\n'); print('\n'.join(w))
