"""N1 composer + tables. python report.py [NRUNS] -> census.json (+ prints the tables). census.md is written from census.json by tables.py.
Every netrun here composes pool fights (fights.jsonl, see netrun2.py); NRUNS netruns per policy per variant on generated maps 1..NRUNS."""
import sys, json, random, statistics as stt
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_E12b')
import netrun2 as nr
P = nr.Pools()
POLS = ['look', 'greedy', 'novice']
import os
REG = os.environ.get('N1_REG', 'third')     # Adjuster regime for tasks 2, 4, 5 (task 3's pick)
RISK = os.environ.get('N1_PLAN', 'risk') == 'risk'      # planner: 'risk' (arrive at the final Rack above its 80th-percentile loss) | 'mean' (SAFETY on the expected end HP)
NAME = dict(look='lookahead-2 (good)', greedy='greedy (okay)', novice='novice (bad)')


def pool(tag, pol, sn):
    v = P.get(tag, pol, sn)
    if not v: raise KeyError((tag, pol, sn))
    return v


def mu_for(tag, pol, regime, mix=None):
    """expected HP lost per map kind for the planner"""
    m = lambda sn: stt.mean(pool(tag, pol, sn))
    r_adj = dict(all=1.0, big=0.0, third=1 / 3, none=0.0)[regime]
    big = regime != 'none'
    return dict(R=r_adj * m('N') + (1 - r_adj) * m('N-') if r_adj < 1 else m('N'), E=m('E' if big else 'E-'), K=m('E' if big else 'E-'), F=m('R' if big else 'R-'))


def runs(tag, pol, regime='all', n=1000, extract_x=None, tier=1, seed0=1, pools=None):
    pools = pools or {sn: pool(tag, pol, sn) for sn in ('N', 'N-', 'E', 'E-', 'R', 'R-') if P.get(tag, pol, sn)}
    mu = {}
    for k, sn in (('R', 'N'), ('E', 'E'), ('K', 'E'), ('F', 'R')):
        if regime == 'all': mu[k] = stt.mean(pools[sn])
        elif k == 'R' and regime in ('big', 'third', 'two'):
            a = stt.mean(pools['N']); b = stt.mean(pools['N-']); mu[k] = b if regime == 'big' else (a / 3 + 2 * b / 3 if regime == 'third' else 2 * a / 3 + b / 3)
        else: mu[k] = stt.mean(pools[sn])
    if RISK:
        fq = sorted(pools['R' if regime != 'none' else 'R-']); mu['Fq'] = fq[int(0.8 * (len(fq) - 1))]
    chooser = 'novice' if pol == 'novice' else 'plan'
    out = []
    for s in range(seed0, seed0 + n):
        rr = random.Random(s * 31 + 5)
        L = nr.gen_map(s, tier, adj_third=regime in ('third', 'two'), adj_p=2 / 3 if regime == 'two' else 1 / 3)
        out.append(nr.compose(L, nr.MAXHP, lambda sn: rr.choice(pools[sn]), mu, chooser, rr, regime, extract_x))
    return out


def fixed(tag, pol, n=1000, regime='all'):
    pools = {sn: pool(tag, pol, sn) for sn in ('N', 'N-', 'E', 'E-', 'R', 'R-') if P.get(tag, pol, sn)}
    out = []
    for s in range(1, n + 1):
        rr = random.Random(s * 31 + 5)
        nn = lambda: 'N' if regime == 'all' or (regime == 'third' and rr.random() < 1 / 3) else 'N-'
        shape = [nn(), nn(), 'E', nn(), 'H', 'R']
        out.append(nr.compose_fixed(shape, nr.MAXHP, lambda sn: rr.choice(pools[sn])))
    return out


def summ(R):
    n = len(R); f = lambda c: round(100 * sum(1 for r in R if c(r)) / n, 1)
    reach = [r for r in R if r.get('reached_final')]
    fin_in = [r['fights'][-1][3] for r in R if r.get('reached_final') and r['fights'] and r['fights'][-1][0] in ('F', 'R', 'R-')]
    surv = [r for r in R if r['survived']]
    return dict(n=n, survive=f(lambda r: r['survived']), clear=f(lambda r: r['cleared']), extract=f(lambda r: r.get('extracted')),
                died=f(lambda r: r['died']), reach_final=f(lambda r: r.get('reached_final')), rack4=f(lambda r: r.get('rack4')),
                fights=round(sum(len(r['fights']) for r in R) / n, 2),
                hp_final_in=round(stt.mean(fin_in), 1) if fin_in else None,
                hp_end=round(stt.mean([r['hp_end'] for r in surv]), 1) if surv else None,
                hp_end_clear=round(stt.mean([r['hp_end'] for r in R if r['cleared']]), 1) if any(r['cleared'] for r in R) else None,
                died_at={k: sum(1 for r in R if r['died'] and r.get('died_kind', r['fights'][-1][0]) == k) for k in ('R', 'E', 'K', 'F', 'N', 'N-', 'R-')},
                normal_lost=round(stt.mean([x[2] for r in R for x in r['fights'] if x[0] in ('R',) and x[1].startswith('N')] or [0]), 2))


def pool_stats(tag, pol):
    o = {}
    for sn in ('N', 'N-', 'E', 'E-', 'R', 'R-'):
        v = P.get(tag, pol, sn)
        if v: o[sn] = dict(n=len(v), lost=round(stt.mean(v), 2), pct=round(100 * stt.mean(v) / nr.MAXHP, 1), sd=round(stt.pstdev(v), 2),
                           zero=round(100 * sum(1 for x in v if x == 0) / len(v)))
    return o


def boot(tag, pol, regime, extract_x=None, B=30, n=300):
    """survival CI: resample every pool with replacement B times"""
    base = {sn: pool(tag, pol, sn) for sn in ('N', 'N-', 'E', 'E-', 'R', 'R-') if P.get(tag, pol, sn)}
    vals = []
    for b in range(B):
        rb = random.Random(1000 + b)
        pb = {sn: [rb.choice(v) for _ in v] for sn, v in base.items()}
        R = runs(tag, pol, regime, n, extract_x, seed0=5000 + b * n, pools=pb)
        vals.append(100 * sum(r['survived'] for r in R) / n)
    vals.sort(); return (round(vals[int(0.05 * B)]), round(vals[int(0.95 * B) - 1]))


if __name__ == '__main__':
    N = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    what = sys.argv[2] if len(sys.argv) > 2 else 'all'
    J = {}
    try: J = json.load(open(nr.HERE + '/census.json')) if what != 'all' else {}
    except Exception: pass
    if what in ('all', 't1'):
        J['pools_base'] = {p: pool_stats('base', p) for p in POLS}
        J['t1'] = {}
        for p in POLS:
            J['t1'][p] = dict(old=summ(fixed('base', p, N)), gen=summ(runs('base', p, 'all', N)), ci=boot('base', p, 'all'),
                              old_third=summ(fixed('base', p, N, 'third')), gen_third=summ(runs('base', p, 'third', N)))
            print('T1', p, J['t1'][p], flush=True)
    if what in ('all', 't2'):
        J['t2'] = {}
        for p in POLS:
            J['t2'][p] = {}
            for x in (None, 6, 9, 12, 15, 18):
                R = runs('base', p, REG, N, x); s = summ(R); s['ci'] = boot('base', p, REG, x, B=20)
                # push-your-luck table: HP after the layer-4 Rack -> share that clear when pushing (no-extract runs)
                J['t2'][p][str(x)] = s
            R0 = runs('base', p, REG, 4 * N, None, seed0=20001)
            bands = {}
            for lo, hi in ((1, 6), (6, 9), (9, 12), (12, 15), (15, 18), (18, 22), (22, 31)):
                X = [r for r in R0 if r.get('hp_after_rack4') is not None and lo <= r['hp_after_rack4'] < hi]
                bands[f'{lo}-{hi - 1}'] = dict(n=len(X), clear=round(100 * sum(r['cleared'] for r in X) / len(X)) if X else None,
                                               fights_left=round(sum(len(r['fights']) - 1 - [x[0] for x in r['fights']].index('K') for r in X) / max(1, len(X)), 2),
                                               died=round(100 * sum(r['died'] for r in X) / len(X)) if X else None)
            J['t2'][p]['bands'] = bands
            print('T2', p, {k: (v.get('survive'), v.get('extract'), v.get('clear')) if 'survive' in v else v for k, v in J['t2'][p].items()}, flush=True)
    if what in ('all', 't3'):
        J['t3'] = {}
        for p in POLS:
            J['t3'][p] = {}
            for reg in ('all', 'big', 'third'):
                s = summ(runs('base', p, reg, N)); s['ci'] = boot('base', p, reg)
                mu = mu_for('base', p, reg); s['normal_pct'] = round(100 * mu['R'] / nr.MAXHP, 1)
                s['fixed'] = summ(fixed('base', p, N, reg))
                J['t3'][p][reg] = s
                print('T3', p, reg, s['normal_pct'], s['survive'], s['ci'], s['fixed']['survive'], flush=True)
    json.dump(J, open(nr.HERE + '/census.json', 'w'), indent=1)
