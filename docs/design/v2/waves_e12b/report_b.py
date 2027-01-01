"""E12b netrun composer on N1's generated maps (regime 'third': Elite and both Racks always have the Adjuster, 1 in 3 Routers flagged; REST; no jack out).
python report_b.py VARIANT_JSON [NRUNS] [REST_PCT]
VARIANT_JSON maps sim node -> pool tag per policy, e.g. '{"greedy": {"N": "ch", "N-": "ch", "E": "ch", "K": "ch:E", "R": "ch_cu2"}}' ('tag:node' reads another node's pool).
Prints survival (CI over 20 pool bootstraps x 300 runs), the per-node loss (% of run HP 30), the normal fight (1/3 N + 2/3 N-) per policy, as one JSON line."""
import sys, json, glob, random, statistics as stt
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_E12b')
import netrun2 as nr
nr.kind_node = lambda kind, adj: {'R': 'N', 'E': 'E', 'K': 'K', 'F': 'R'}[kind] + ('' if adj else '-')
P = {}
for fn in glob.glob(nr.HERE + '/pools/*.jsonl'):
    for line in open(fn):
        x = json.loads(line); P.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']


def pools_for(pol, spec):
    out = {}
    for sn, t in spec.items():
        tag, _, nd = t.partition(':'); nd = nd or sn
        v = [P[(tag, pol, nd)][s] for s in sorted(P.get((tag, pol, nd), {}))]
        if not v: raise KeyError((tag, pol, nd))
        out[sn] = v
    return out


def runs(pol, pools, n, seed0=1):
    mu = dict(R=stt.mean(pools['N']) / 3 + 2 * stt.mean(pools['N-']) / 3, E=stt.mean(pools['E']), K=stt.mean(pools['K']), F=stt.mean(pools['R']))
    fq = sorted(pools['R']); mu['Fq'] = fq[int(0.8 * (len(fq) - 1))]
    chooser = 'novice' if pol == 'novice' else 'plan'; out = []
    for s in range(seed0, seed0 + n):
        rr = random.Random(s * 31 + 5)
        L = nr.gen_map(s, 1, adj_third=True, adj_p=1 / 3)
        out.append(nr.compose(L, nr.MAXHP, lambda sn: rr.choice(pools[sn]), mu, chooser, rr, 'third', None))
    return out


def surv(R): return round(100 * sum(r['survived'] for r in R) / len(R), 1)


if __name__ == '__main__':
    V = json.loads(sys.argv[1]); N = int(sys.argv[2]) if len(sys.argv) > 2 else 1000
    if len(sys.argv) > 3: nr.REST_HEAL = int(sys.argv[3]) * nr.MAXHP // 100
    res = dict(variant=V, rest_heal=nr.REST_HEAL, n=N)
    for pol, spec in V.items():
        pl = pools_for(pol, spec); R = runs(pol, pl, N)
        bs = []
        for b in range(20):
            rb = random.Random(1000 + b); pb = {k: [rb.choice(v) for _ in v] for k, v in pl.items()}
            bs.append(surv(runs(pol, pb, 300, 5000 + 300 * b)))
        bs.sort()
        pct = {k: round(100 * stt.mean(v) / nr.MAXHP, 1) for k, v in pl.items()}
        res[pol] = dict(survive=surv(R), ci=(bs[1], bs[-2]), normal=round(pct['N'] / 3 + 2 * pct['N-'] / 3, 1), pct=pct, npool={k: len(v) for k, v in pl.items()},
                        fights=round(stt.mean(len(r['fights']) for r in R), 2),
                        died_final=round(100 * sum(1 for r in R if r['died'] and r.get('died_kind') == 'F') / N, 1),
                        hp_final_in=round(stt.mean([r['hp_final_in'] for r in R if r.get('hp_final_in') is not None] or [0]), 1))
    print(json.dumps(res), flush=True)
    open(nr.HERE + '/survival.jsonl', 'a').write(json.dumps(res) + '\n')
