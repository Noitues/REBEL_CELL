"""M3 task 3: the breach budget. The HQ ladder as GDD 4.2 / 11.6 size it: 5 fights (4 Routers with the Adjuster, as at HUNTED, + 1 Elite),
ward rests on rungs 5 and 8 heal 9, a mini-boss Rack (the T4 Rack lineup), then the Genome Core = a Rack with one wave fewer (Breach Exploit),
waves entering -1 HP (Virus Exploit), and +25 % unit / Adjuster HP per INFECTED (cap 2). Bugs ride in at min(2, INFECTED) in every fight.
T4 veteran (B1 build: 3 shot chips + 2 soaks, provisional T4 lever 3 units width 5), run HP 33, no jack out on the ladder.
Okay = greedy (sv4E / c4g_* pools), good = lookahead-2 (c4l*; Bugs on its N / E / mini-Rack scaled by the greedy Bug ratio).
python task3.py -> task3.json"""
import sys
sys.dont_write_bytecode = True
import json, glob, random, os, statistics as stt
RUNHP = 33; REST = 9
P = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M2/t/pools/sv4E.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M3/t/pools/*.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        P.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']
L = lambda t, p, n: [v for _, v in sorted(P.get((t, p, n), {}).items())]


def ladder(nn=4, ne=1):
    """rung order: fights, ward rest after the first half, the rest, ward rest, mini-boss Rack, Core"""
    f = ['N'] * nn + ['E'] * ne
    h = (len(f) + 1) // 2
    return f[:h] + ['H'] + f[h:] + ['H', 'R', 'C']


def pools(pol, k):
    if pol == 'greedy':
        tag = {0: 'sv4E', 1: 'c4g_b1', 2: 'c4g_b2'}[k]
        return dict(N=L(tag, 'greedy', 'N'), E=L(tag, 'greedy', 'E'), R=L(tag, 'greedy', 'R'), C=L('c4g_core%d' % k, 'greedy', 'R'))
    g0 = pools('greedy', 0); gk = pools('greedy', k)
    ratio = {n: (stt.mean(gk[n]) / stt.mean(g0[n])) for n in ('N', 'E', 'R')}
    out = {n: [v * ratio[n] for v in L('c4l', 'look', n)] for n in ('N', 'E', 'R')}
    core = L('c4l_core%d' % k, 'look', 'R')
    if not core:     # no good-player Core pool at this INFECTED count: interpolate the good Core by the greedy Core ratio
        c0 = L('c4l_core0', 'look', 'R'); out['C'] = [v * stt.mean(gk['C']) / stt.mean(g0['C']) for v in c0]
    else: out['C'] = core
    return out


def surv(pl, lad, n=20000, seed=1):
    rr = random.Random(seed); ok = 0; dead_at = {}
    for _ in range(n):
        hp = RUNHP; died = None
        for node in lad:
            if node == 'H': hp = min(RUNHP, hp + REST); continue
            hp -= rr.choice(pl[node])
            if hp <= 0: died = node; break
        if died is None: ok += 1
        else: dead_at[died] = dead_at.get(died, 0) + 1
    return round(100 * ok / n, 1), {k: round(100 * v / n, 1) for k, v in sorted(dead_at.items())}


def boot(pl, lad, B=20):
    vs = []
    for b in range(B):
        rb = random.Random(500 + b); pb = {k: [rb.choice(v) for _ in v] for k, v in pl.items()}
        vs.append(surv(pb, lad, 3000, 9000 + b)[0])
    vs.sort(); return (vs[1], vs[-2])


if __name__ == '__main__':
    res = {}
    for pol in ('greedy', 'look'):
        for k in (0, 1, 2):
            try: pl = pools(pol, k)
            except (ZeroDivisionError, stt.StatisticsError): continue
            if not all(pl.values()): continue
            s, d = surv(pl, ladder()); ci = boot(pl, ladder())
            res['%s_%d' % (pol, k)] = dict(survive=s, ci=ci, died_at=d, means={n: round(stt.mean(v), 2) for n, v in pl.items()}, n={n: len(v) for n, v in pl.items()})
            print(pol, k, res['%s_%d' % (pol, k)], flush=True)
    for pol in ('greedy', 'look'):
        try: pl = pools(pol, 0)
        except (ZeroDivisionError, stt.StatisticsError): continue
        if not all(pl.values()): continue
        sweep = {}
        for nf in range(2, 9):
            lad = ladder(nf - 1, 1); sweep[nf] = surv(pl, lad)[0]
        res['fights_%s' % pol] = sweep; print(pol, 'fight count sweep (normal fights incl. 1 Elite, + mini-Rack + Core):', sweep, flush=True)
    json.dump(res, open('task3.json', 'w'), indent=1)
