"""E12b gap table: python gap.py -> per candidate: greedy / L2 / L3 % of run HP 30 per normal Router fight (Adjuster in), paired L2 - L3 and greedy - L2 with se,
SET use, the hide check, card use; plus the planner-view bias on seeds 1-20 (E12 census per-seed results, planners that saw the sectors early)."""
import json, glob, statistics as stt
H = 'D:/rc_tmp/combat_concepts/D4_E12b'
P = {}
for fn in glob.glob(H + '/pools/gap_*.jsonl'):
    for l in open(fn):
        x = json.loads(l); P.setdefault((x['tag'], x['policy']), {})[x['seed']] = x
OLD = {}
for l in open('D:/rc_tmp/combat_concepts/D4_E12/tuning/cand12.jsonl'):
    x = json.loads(l)
    for pol in ('greedy', 'look', 'look3'):
        if pol in x: OLD[(x['tag'], pol)] = {int(k): v for k, v in x[pol]['per'].items()}
OLDT = dict(gap_off='c_off', gap_ch='c_t2s_w3', gap_tw='c_twls')


def pair(a, b, seeds=None):
    S = sorted(set(a) & set(b) & (set(seeds) if seeds else set(a)))
    d = [a[s] - b[s] for s in S]
    if len(d) < 2: return None
    m = stt.mean(d); se = stt.stdev(d) / len(d) ** 0.5
    return dict(n=len(d), pp=round(100 * m / 30, 2), se=round(100 * se / 30, 2))


out = {}
for tag in ('gap_off', 'gap_ch', 'gap_tw'):
    L = {p: {s: f['lost'] for s, f in P.get((tag, p), {}).items()} for p in ('greedy', 'look', 'look3')}
    o = {p: dict(n=len(v), pct=round(100 * stt.mean(v.values()) / 30, 2) if v else None) for p, v in L.items()}
    o['L2_minus_L3'] = pair(L['look'], L['look3']); o['G_minus_L2'] = pair(L['greedy'], L['look'])
    o['L2_minus_L3_s1_20'] = pair(L['look'], L['look3'], range(1, 21))
    ot = OLDT[tag]
    if (ot, 'look') in OLD and (ot, 'look3') in OLD:
        old_gap = {s: OLD[(ot, 'look')][s] - OLD[(ot, 'look3')][s] for s in OLD[(ot, 'look')] if s in OLD[(ot, 'look3')]}
        new_gap = {s: L['look'][s] - L['look3'][s] for s in L['look'] if s in L['look3']}
        o['bias_old_minus_new_gap_s1_20'] = pair(old_gap, new_gap, range(1, 21))
        o['old_L2_minus_new_L2'] = pair(OLD[(ot, 'look')], L['look'], range(1, 21)); o['old_L3_minus_new_L3'] = pair(OLD[(ot, 'look3')], L['look3'], range(1, 21))
    o['hidechk'] = all(f['hidechk'] for p in ('greedy', 'look', 'look3') for f in P.get((tag, p), {}).values())
    f3 = P.get((tag, 'look3'), {}).values()
    o['l3_sets'] = (sum(f['sets'] for f in f3), sum(f['setd'] for f in f3))
    cu = {}
    for p in ('greedy', 'look', 'look3'):
        T = [t for f in P.get((tag, p), {}).values() for t in f['cards']]
        if T:
            names = sorted({c for t in T for c in t})
            cu[p] = {c: round(sum(1 for t in T if c in t) / len(T), 3) for c in names}
            cu[p]['turns'] = round(len(T) / len(P[(tag, p)]), 2)
    o['cards'] = cu
    out[tag] = o
    print(tag, json.dumps({k: v for k, v in o.items() if k != 'cards'}))
    print('   cards', json.dumps(cu))
json.dump(out, open(H + '/gap.json', 'w'), indent=1)
