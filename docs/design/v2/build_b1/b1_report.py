"""B1 tables: python b1_report.py [NRUNS]  -> b1.json + b1.md.
Pools: fights_n1.jsonl (N1's starting-deck pools, read-only copy) + fights_greedy.jsonl + fights_look.jsonl (B1). Netruns compose pool fights on generated
maps (netrun2, N1 method), Adjuster regime 'third' (GDD 2.5), REST 9, no jack out; run HP = 30 + Rank for a veteran (rank reward +1 run HP pip)."""
import sys, json, random, statistics as stt, os
HERE = 'D:/rc_tmp/combat_concepts/D4_B1'
with open(HERE + '/fights.jsonl', 'w') as out:                       # report.py reads HERE/fights.jsonl: merge the queues
    for f in ('fights_n1.jsonl', 'fights_greedy.jsonl', 'fights_look.jsonl', 'fights_sweep.jsonl', 'fights_bugtop.jsonl', 'fights_lookbug.jsonl', 'fights_sweep2.jsonl', 'fights_looktop.jsonl', 'fights_gtop.jsonl'):
        if os.path.exists(HERE + '/' + f): out.write(open(HERE + '/' + f).read())
sys.path.insert(0, HERE)
import report as R, netrun2 as nr
N = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
POLS = ['greedy', 'look', 'novice']
NAME = dict(look='lookahead-2', greedy='greedy', novice='novice')
# starting-deck pools per tier: N1 tags + B1's lookahead-2 completions
START = {1: dict(N=['base'], E=['base'], R=['base']), 2: dict(N=['c3w6', 's2t2'], E=['base'], R=['base']),
         3: dict(N=['c3w6wu3', 's3t3'], E=['c3w6wu3', 's3t3'], R=['c3w6wu3', 's3t3']), 4: dict(N=['T4', 'c3w6wu3w6', 's4t4'], E=['T4', 's4t4'], R=['T4', 's4t4'])}
VET = {2: 'v2t2', 3: 'v3t3', 4: 'v4t4'}
RANK = {1: 0, 2: 1, 3: 2, 4: 3}
BUILD = {1: 'starting deck', 2: '1 chip (BURST +1 shot) + 1 Daemon (FREE SOAK x1) + Rank 1 (+1 run HP = 31)',
         3: '2 chips (both BURSTs +1 shot) + 1 Daemon (FREE SOAK x1) + Rank 2 (32 HP)',
         4: '3 chips (both BURSTs + TURRET +1 shot) + 2 Daemons (FREE SOAK x1, repeated = x2) + Rank 3 (33 HP)'}


def pools_of(tags, pol):
    o = {}
    for sn, key in (('N', 'N'), ('N-', 'N'), ('E', 'E'), ('R', 'R')):
        d = {}
        for tag in tags[key]: d.update(R.P.d.get((tag, pol, sn), {}))
        if d: o[sn] = [v for _, v in sorted(d.items())]
    return o


def seeds_of(tags, pol):
    o = {}
    for sn, key in (('N', 'N'), ('N-', 'N'), ('E', 'E'), ('R', 'R')):
        d = {}
        for tag in tags[key]: d.update(R.P.d.get((tag, pol, sn), {}))
        o[sn] = d
    return o


def paired(a, b):
    """same fight seeds (same lineup, rotation and Adjuster schedule; only the draws and the build differ): (this mix, reference mix, x, n N / N-),
    plus per node kind; None when a kind has no shared seed"""
    out = {}
    for sn in ('N', 'N-', 'E', 'R'):
        sh = sorted(set(a[sn]) & set(b[sn]))
        out[sn] = (round(stt.mean(a[sn][x] for x in sh), 2), round(stt.mean(b[sn][x] for x in sh), 2), len(sh)) if sh else None
    if out['N'] and out['N-']:
        m = out['N'][0] / 3 + 2 * out['N-'][0] / 3; r = out['N'][1] / 3 + 2 * out['N-'][1] / 3
        out['mix'] = (round(m, 2), round(r, 2), round(m / r, 2) if r else None)
    return out


def one(tag): return dict(N=[tag], E=[tag], R=[tag])


def survival(o, pol, tier, hp, B=20, n=300):
    if not all(x in o for x in ('N', 'N-', 'E', 'R')): return None
    nr.MAXHP = hp
    s = R.summ(R.runs(None, pol, 'third', N, tier=tier, pools=o))
    vals = []
    for b in range(B):
        rb = random.Random(1000 + b); pb = {sn: [rb.choice(v) for _ in v] for sn, v in o.items()}
        vals.append(R.summ(R.runs(None, pol, 'third', n, tier=tier, seed0=5000 + b * n, pools=pb))['survive'])
    vals.sort(); nr.MAXHP = 30
    return dict(survive=s['survive'], ci=(round(vals[int(0.05 * B)]), round(vals[int(0.95 * B) - 1])), fights=s['fights'], hp_final_in=s['hp_final_in'], died_at=s['died_at'])


def fixed_surv(o, hp, n):
    """the old census path (N, N, E, N, REST, Rack; 1 in 3 Routers with the Adjuster): no route choice, so a build cannot buy extra fights"""
    nr.MAXHP = hp; out = []
    for sd in range(1, n + 1):
        rr = random.Random(sd * 31 + 5); nn_ = lambda: 'N' if rr.random() < 1 / 3 else 'N-'
        out.append(nr.compose_fixed([nn_(), nn_(), 'E', nn_(), 'H', 'R'], hp, lambda sn: rr.choice(o[sn])))
    nr.MAXHP = 30; return round(100 * sum(r['survived'] for r in out) / n, 1)


def hp_needed(o, pol, tier, target):
    """smallest run HP (30..60) whose generated-map survival reaches target (the 'how big a build' read in HP pips)"""
    if not all(x in o for x in ('N', 'N-', 'E', 'R')): return None
    for hp in range(30, 61):
        if fixed_surv(o, hp, 1000) >= target: return hp
    return '>60'


def row(o, pol, tier, hp):
    m = lambda sn: round(stt.mean(o[sn]), 2) if sn in o else None
    a, b = m('N'), m('N-')
    mix = round(a / 3 + 2 * b / 3, 2) if a is not None and b is not None else None
    se = None
    if a is not None and b is not None and len(o['N']) > 1 and len(o['N-']) > 1:
        se = round((stt.variance(o['N']) / len(o['N']) / 9 + 4 * stt.variance(o['N-']) / len(o['N-']) / 9) ** 0.5, 2)
    d = dict(N=a, Nm=b, mix=mix, se=se, E=m('E'), R=m('R'), n={sn: len(o.get(sn, [])) for sn in ('N', 'N-', 'E', 'R')}, hp=hp)
    d['run'] = survival(o, pol, tier, hp)
    if d['run']: d['run']['fixed'] = fixed_surv(o, hp, N)
    return d


J = dict(t1={}, t2={}, hpneed={})
for pol in POLS:
    J['t1'][pol] = {}
    for k in (1, 2, 3, 4):
        st_ = row(pools_of(START[k], pol), pol, k, 30)
        vt = row(pools_of(one(VET[k]), pol), pol, k, 30 + RANK[k]) if k in VET else st_
        if k in VET: vt['paired'] = paired(seeds_of(one(VET[k]), pol), seeds_of(START[k], pol))
        J['t1'][pol][str(k)] = dict(start=st_, vet=vt)
        print('T1', pol, k, 'start', st_, '\n   vet', vt, flush=True)
    t1s = J['t1'][pol]['1']['start']['run']
    if t1s: t1s = dict(survive=t1s['fixed'])
    if t1s:
        J['hpneed'][pol] = {}
        for k in (2, 3, 4):
            J['hpneed'][pol][str(k)] = dict(start=hp_needed(pools_of(START[k], pol), pol, k, t1s['survive']),
                                            vet=hp_needed(pools_of(one(VET[k]), pol), pol, k, t1s['survive']))
        print('HPNEED', pol, J['hpneed'][pol], flush=True)
for pol in POLS:
    J['t2'][pol] = {}
    for k in (1, 3):
        for nb in (0, 1, 2):
            o = pools_of(START[k], pol) if nb == 0 else pools_of(one(f'bug{nb}t{k}'), pol)
            J['t2'][pol][f'{k}_{nb}'] = row(o, pol, k, 30)
            if nb: J['t2'][pol][f'{k}_{nb}']['paired'] = paired(seeds_of(one(f'bug{nb}t{k}'), pol), seeds_of(START[k], pol))
            print('T2', pol, k, nb, J['t2'][pol][f'{k}_{nb}'], flush=True)
SWEEP = [('c1t3', 3, 30, '1 chip (BURST +1 shot) only'), ('d1t3', 3, 30, '1 Daemon (FREE SOAK x1) only'), ('k3t3', 3, 32, 'T3 veteran with block chips (both SHIELDs +1 block) + FREE SOAK x1 + Rank 2'),
         ('c1t4', 4, 30, '1 chip (BURST +1 shot) only'), ('c2t4', 4, 30, '2 chips (both BURSTs +1 shot) only'), ('c2d1t2', 2, 31, '2 chips (both BURSTs +1 shot) + FREE SOAK x1 + Rank 1 (31)'), ('k4t4', 4, 33, 'T4 veteran with block chips (both SHIELDs + REPAIR +1 block) + FREE SOAK x2 + Rank 3'),
         ('v3t3', 3, 30, 'T3 typical veteran without the rank HP (30)'), ('v4t4', 4, 30, 'T4 typical veteran without the rank HP (30)'), ('v2t2', 2, 30, 'T2 typical veteran without the rank HP (30)')]
J['sweep'] = {}
for tag, k, hp, name in SWEEP:
    o = pools_of(one(tag), 'greedy')
    if all(x in o for x in ('N', 'N-', 'E', 'R')):
        J['sweep'][tag] = dict(tier=k, name=name, **row(o, 'greedy', k, hp)); print('SWEEP', tag, J['sweep'][tag], flush=True)
json.dump(J, open(HERE + '/b1.json', 'w'), indent=1)
