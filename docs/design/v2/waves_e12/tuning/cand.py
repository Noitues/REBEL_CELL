"""E12 candidate census: standalone Router-normal fights at full RUN HP, the same seeds for every policy (paired).
python tuning/cand.py TAG NG NL N3 [NS] [NN] [node]   (env E_E12 etc. picks the rule; E_PROCS processes)
Appends one JSON line to tuning/cand12.jsonl and prints a summary: HP lost per fight (pips, % of RUN HP), the paired look3 - look gap, turns, card use."""
import sys, os, json, time
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_E12'); sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_E12/tuning')
import sim, fast
from multiprocessing import Pool
OUT = 'D:/rc_tmp/combat_concepts/D4_E12/tuning/cand12.jsonl'
MAXHP_PCT = 30.0     # % of the chosen RUN HP 30 (fight mode plays at MAXHP)


def one(a):
    pol, seed, node = a
    del fast.SETSTAT[:]
    f = fast.play_fight(('E', seed, pol, 0, None, node))
    f['setn'] = sum(fast.SETSTAT); f['setd'] = len(fast.SETSTAT)
    f.pop('pips', None); f.pop('fv', None)
    return pol, seed, f


if __name__ == '__main__':
    tag = sys.argv[1]; ns = [int(x) for x in sys.argv[2:7]] + [0] * 5
    node = sys.argv[7] if len(sys.argv) > 7 else 'N'
    pols = [('greedy', ns[0]), ('look', ns[1]), ('look3', ns[2]), ('strong', ns[3]), ('novice', ns[4])]
    jobs = [(p, s, node) for p, n in sorted(pols, key=lambda x: {'look3': 0, 'strong': 1, 'look': 2}.get(x[0], 3)) for s in range(1, n + 1)]
    t0 = time.time()
    with Pool(int(os.environ.get('E_PROCS', 4))) as pl:
        res = pl.map(one, jobs, chunksize=1)
    by = {}
    for p, s, f in res: by.setdefault(p, {})[s] = f
    out = dict(tag=tag, node=node, env={k: v for k, v in os.environ.items() if k.startswith('E_')}, secs=round(time.time() - t0))
    line = f'{tag} [{node}]'
    for p, F in by.items():
        L = [F[s]['lost'] for s in sorted(F)]
        T = [t for s in sorted(F) for t in F[s]['turns']]
        out[p] = dict(n=len(L), lost=sum(L) / len(L), pct=100 * sum(L) / len(L) / MAXHP_PCT, turns=sum(F[s]['nturns'] for s in F) / len(L),
                      win=sum(F[s]['win'] for s in F) / len(L), cards=fast.cw(T), per=dict((s, F[s]['lost']) for s in sorted(F)),
                      setn=sum(F[s]['setn'] for s in F), setd=sum(F[s]['setd'] for s in F), zero=sum(1 for x in L if x == 0) / len(L))
        line += f" | {p} {out[p]['lost']:.2f}p {out[p]['pct']:.1f}% t{out[p]['turns']:.2f} w{out[p]['win']:.0%}"
    for a, b in (('look', 'look3'), ('look', 'strong'), ('greedy', 'look')):
        if a in by and b in by:
            S = sorted(set(by[a]) & set(by[b]))
            dif = [by[a][s]['lost'] - by[b][s]['lost'] for s in S]
            if S:
                m = sum(dif) / len(S); sd = (sum((x - m) ** 2 for x in dif) / max(1, len(S) - 1)) ** 0.5
                out[f'gap_{a}_{b}'] = dict(n=len(S), mean=m, pct=100 * m / MAXHP_PCT, se_pct=100 * sd / len(S) ** 0.5 / MAXHP_PCT)
                line += f" | {a}-{b} {100 * m / MAXHP_PCT:+.1f}pp (se {out[f'gap_{a}_{b}']['se_pct']:.1f}, n {len(S)})"
    if 'look3' in out: line += f" | l3 set {out['look3']['setn']}/{out['look3']['setd']}"
    allc = {}
    for p in by:
        for c, v in out[p]['cards'].items(): allc.setdefault(c, []).append(v)
    line += f" | min card {min(((c, round(min(v), 2)) for c, v in allc.items()), key=lambda x: x[1])} | {out['secs']}s"
    open(OUT, 'a').write(json.dumps(out) + '\n')
    print(line, flush=True)
