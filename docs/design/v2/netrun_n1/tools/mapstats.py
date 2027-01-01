"""map shape check: python tools/mapstats.py [N] -- layer sizes, kinds per layer, fights on a path (min / max over paths)"""
import sys, collections
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1')
import netrun2 as nr
N = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
kinds = collections.Counter(); per_layer = collections.defaultdict(collections.Counter); fmin = []; fmax = []; npaths = []; restl = collections.Counter()
k4 = 0; avoid_k = 0; avoid_e = 0
for s in range(1, N + 1):
    L = nr.gen_map(s, 1)
    for l in L:
        for x in l: kinds[x['kind']] += 1; per_layer[x['layer']][x['kind']] += 1
    ps = [p for x in L[0] for p in nr.paths_from(L, x['id'])]
    fc = [sum(1 for q in p if nr.node_of(L, q)['kind'] in nr.FIGHT) for p in ps]
    fmin.append(min(fc)); fmax.append(max(fc)); npaths.append(len(ps))
    avoid_k += any(not any(nr.node_of(L, q)['kind'] == 'K' for q in p) for p in ps)
    avoid_e += any(not any(nr.node_of(L, q)['kind'] == 'E' for q in p) for p in ps)
    for l in L:
        for x in l:
            if x['kind'] == 'H': restl[x['layer']] += 1
print('maps', N, 'kinds per map', {k: round(v / N, 2) for k, v in sorted(kinds.items())})
for ln in sorted(per_layer): print(' layer', ln, {k: round(v / N, 2) for k, v in sorted(per_layer[ln].items())})
print('fights on a path: min', round(sum(fmin) / N, 2), 'max', round(sum(fmax) / N, 2), '| paths per map', round(sum(npaths) / N, 1))
print('REST layers', dict(restl), '| maps with a path avoiding the layer-4 Rack', round(100 * avoid_k / N), '% | avoiding every Elite', round(100 * avoid_e / N), '%')
