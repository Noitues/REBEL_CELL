import json, m1_core as C
for nd in ('N', 'R'):
    a = {}
    for l in open('t/pools/t1chk.jsonl'):
        x = json.loads(l)
        if x['node'] == nd: a[x['seed']] = x['lost']
    b = C.P[('m1', 'greedy', nd)]
    print(nd, len(a), 'mismatch vs root m1 pool:', sum(a[s] != b[s] for s in a))
