"""M2 core: m1_core plus Bug-card pools, the t/ tier pools, and two route modes for the agency read ('careful' avoids optional Elites and the layer-4 Rack, 'hungry' takes them all)."""
import sys, json, glob, random, statistics as stt
import m1_core as C
import netrun2 as nr
from netrun2 import node_of, paths_from, FIGHT, REWARD

ALL = dict(C.P)
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M2/t/pools/*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M7/t/pools/*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M8/t/pools/*.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        ALL.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']


def spec_for(tag): return {'N': tag, 'N-': tag, 'E': tag, 'K': tag + ':E', 'R': tag}


_plan0 = C.plan_next


def path_key(L, p, mode):
    ne = sum(1 for q in p if node_of(L, q)['kind'] in ('E', 'K'))
    rw = sum(REWARD[node_of(L, q)['kind']] for q in p)
    return (-ne if mode == 'careful' else ne, rw)


def plan_next(L, cur, hp, mu, chooser, rr):
    if chooser not in ('careful', 'hungry'): return _plan0(L, cur, hp, mu, chooser, rr)
    nxt = node_of(L, cur)['next'] if cur else [x['id'] for x in L[0]]
    if len(nxt) == 1: return nxt[0]
    best = None
    for nid in nxt:
        for p in paths_from(L, nid):
            sc = (path_key(L, p, chooser), -nid[1])
            if best is None or sc > best[0]: best = (sc, nid)
    return best[1]


C.plan_next = plan_next          # compose() looks plan_next up in m1_core's globals


def runs2(pol, pools, jack, n, seed0, adj_p, elite_pct, mode='plan', runhp=30):
    """m1_core.runs with a route mode: 'plan' (the okay-play planner, as M1), 'careful', 'hungry'"""
    C.RUNHP = runhp
    mu = C.mus(pools, adj_p); rk = pools['R']; mu['Fq'] = sorted(rk)[int(0.8 * (len(rk) - 1))]
    out = []
    for s in range(seed0, seed0 + n):
        rr = random.Random(s * 31 + 5)
        L = nr.gen_map(s, 1, elite_pct=elite_pct, adj_third=True, adj_p=adj_p)
        fi = rr.randrange(len(rk))
        out.append(C.compose(L, runhp, lambda sn: rr.choice(pools[sn]), mu, mode, rr, jack, rk[fi], False))
    C.RUNHP = 30
    return out
