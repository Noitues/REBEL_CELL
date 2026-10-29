"""M3 task 2: the PATCH star in the N1/M1 jack-out composer. Fight records come from the M3 challenge pools (t/pools: c1g greedy, c1n novice,
c1l lookahead-2; T1 under E12b, E_SCLEAN=1 so 'clean' = take at most 1 pip). Each fight's 3 drawn challenges are the sim's own seeded draw
('chosen'); each challenge slot names its reward type, PATCH with probability 1/6; a met PATCH challenge pays +2 run HP at once (capped at
run HP), at most one PATCH per fight. Before = the same composer with no PATCH. python task2.py [N]"""
import sys
sys.dont_write_bytecode = True
import json, glob, random, os, statistics as stt
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import m1_core as C
import netrun2 as nr
from netrun2 import node_of, FIGHT

P_PATCH = float(os.environ.get('M3_PP', 1 / 6)); PATCH = int(os.environ.get('M3_PV', 2)); RUNHP = 30
TAG = dict(greedy='c1g', novice='c1n', look='c1l')
REC = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M3/t/pools/*.jsonl'):
    for line in open(fn):
        x = json.loads(line); REC.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x


def pools(pol):
    t = TAG[pol]; out = {}
    for sn, nd in (('N', 'N'), ('N-', 'N-'), ('E', 'E'), ('K', 'E'), ('R', 'R')):
        d = REC.get((t, pol, nd), {}); out[sn] = [d[s] for s in sorted(d)]
    return out


def patch_of(rec, rr, on):
    """+2 if any met drawn challenge names PATCH (each slot 1/6), at most one per fight"""
    if not on: return 0
    got = 0
    for c in rec['chosen']:
        pay = rr.random() < P_PATCH
        if pay and rec['ch'][c]: got = PATCH
    return got


def compose(L, hp, draw, mu, chooser, rr, jack, frec, on):
    cur = None; rec = dict(survived=False, died=False, cleared=False, extracted=False, patches=0, met=0, fights=0)
    while True:
        cur = C.plan_next(L, cur, hp, mu, chooser, rr)
        n = node_of(L, cur); k = n['kind']
        if k == 'H': hp = min(RUNHP, hp + nr.REST_HEAL)
        elif k in FIGHT:
            sn = C.kind_node(k, nr.adj_in(k, n['adj'], 'third')); f = frec if k == 'F' else draw(sn)
            hp -= f['lost']; rec['fights'] += 1
            if hp <= 0: rec['died'] = True; return rec
            g = patch_of(f, rr, on); hp = min(RUNHP, hp + g); rec['patches'] += g > 0; rec['met'] += sum(1 for c in f['chosen'] if f['ch'][c])
        if jack and k != 'F' and ((k == 'K' and hp < jack[0]) or (n['layer'] == C.LAST and hp < jack[1])):
            rec.update(survived=True, extracted=True); return rec
        if not n['next']: rec.update(survived=True, cleared=True); return rec


def runs(pol, on, n, seed0=1, jack=(9, 9), pl=None):
    pl = pl or pools(pol); C.RUNHP = RUNHP
    lost = {sn: [x['lost'] for x in v] for sn, v in pl.items()}
    mu = C.mus(lost, 1 / 3)
    if on and os.environ.get('M3_AWARE', '1') == '1':     # the planner knows the expected PATCH per fight (met drawn challenges x 1/6, at most one)
        for k, sn in (('E', 'E'), ('K', 'K'), ('F', 'R')):
            mu[k] -= PATCH * stt.mean(1 - (1 - P_PATCH) ** sum(1 for c in x['chosen'] if x['ch'][c]) for x in pl[sn])
        mu['R'] -= PATCH * (stt.mean(1 - (1 - P_PATCH) ** sum(1 for c in x['chosen'] if x['ch'][c]) for x in pl['N']) / 3
                            + 2 * stt.mean(1 - (1 - P_PATCH) ** sum(1 for c in x['chosen'] if x['ch'][c]) for x in pl['N-']) / 3)
    rk = sorted(pl['R'], key=lambda x: x['seed']); mu['Fq'] = sorted(x['lost'] for x in rk)[int(0.8 * (len(rk) - 1))]
    chooser = 'novice' if pol == 'novice' else 'plan'; out = []
    for s in range(seed0, seed0 + n):
        rr = random.Random(s * 31 + 5); L = nr.gen_map(s, 1, adj_third=True, adj_p=1 / 3)
        fi = rr.randrange(len(rk)); rp = random.Random(s * 977 + 3)
        out.append(compose(L, RUNHP, lambda sn: rr.choice(pl[sn]), mu, chooser, rp, jack, rk[fi], on))
    return out


def summ(R):
    p = lambda f: round(100 * sum(1 for r in R if f(r)) / len(R), 1)
    return dict(survive=p(lambda r: r['survived']), clear=p(lambda r: r['cleared']), jack=p(lambda r: r['extracted']),
                patches=round(stt.mean(r['patches'] for r in R), 2), met_per_fight=round(sum(r['met'] for r in R) / max(1, sum(r['fights'] for r in R)), 3))


def boot(pol, on, B=20, n=300):
    base = pools(pol); vs = []
    for b in range(B):
        rb = random.Random(1000 + b); pb = {sn: [rb.choice(v) for _ in v] for sn, v in base.items()}
        vs.append(summ(runs(pol, on, n, 5000 + b * n, pl=pb))['survive'])
    vs.sort(); return (vs[1], vs[-2])


if __name__ == '__main__':
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 3000
    pols = [p for p in ('look', 'greedy', 'novice') if all(pools(p).values())] if len(sys.argv) < 3 else sys.argv[2].split(',')
    res = {}
    for pol in pols:
        pl = pools(pol)
        ch = {c: round(sum(x['ch'][c] for v in pl.values() for x in v) / sum(len(v) for v in pl.values()), 3) for c in ('scrap', 'card', 'daemon', 'clean')}
        res[pol] = dict(n={k: len(v) for k, v in pl.items()}, met=ch, before=summ(runs(pol, False, n)), after=summ(runs(pol, True, n)),
                        ci_before=boot(pol, False), ci_after=boot(pol, True))
        print(pol, json.dumps(res[pol]), flush=True)
    json.dump(res, open('task2_%s_p%.2f_v%d.json' % ('_'.join(pols), P_PATCH, PATCH), 'w'), indent=1)
