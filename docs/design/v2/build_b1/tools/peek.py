"""interim paired means: python tools/peek.py  (B1 tag vs the starting-deck pool on the same seeds)"""
import json, collections, glob
d = collections.defaultdict(dict)
for f in glob.glob('D:/rc_tmp/combat_concepts/D4_B1/fights_*.jsonl'):
    for l in open(f):
        try: x = json.loads(l)
        except ValueError: continue
        d[(x['tag'], x['policy'], x['node'])][x['seed']] = x['lost']
START = {1: 'base', 2: 'c3w6', 3: 'c3w6wu3', 4: 'T4'}
REF = {'v2t2': 2, 'v3t3': 3, 'v4t4': 4, 'bug1t1': 1, 'bug2t1': 1, 'bug1t3': 3, 'bug2t3': 3, 's3t3': 3, 's2t2': 2, 's4t4': 4}
for (tag, pol, node), v in sorted(d.items()):
    if tag not in REF: continue
    k = REF[tag]; ref = {}
    for t in ([START[k]] + (['c3w6wu3w6'] if k == 4 else [])):
        ref.update(d.get((t if not (k == 2 and node[0] in 'ER') else 'base', pol, node), {}))
    if k == 2 and node[0] in 'ER': ref = d.get(('base', pol, node), {})
    sh = [s for s in v if s in ref]
    m = sum(v.values()) / len(v)
    r = f"start same seeds {sum(ref[s] for s in sh) / len(sh):.2f} vs {sum(v[s] for s in sh) / len(sh):.2f} (n {len(sh)})" if sh else 'no ref'
    print(tag, pol, node, len(v), round(m, 2), r)
