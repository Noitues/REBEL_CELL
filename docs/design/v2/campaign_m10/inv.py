import json, glob, collections
for d in ('D:/rc_tmp/combat_concepts/D4_M2/pools', 'D:/rc_tmp/combat_concepts/D4_M2/t/pools'):
    cnt = collections.Counter(); env = {}; secs = collections.defaultdict(float)
    for fn in glob.glob(d + '/*.jsonl'):
        for line in open(fn):
            try: x = json.loads(line)
            except ValueError: continue
            k = (x['tag'], x['policy'], x['node']); cnt[k] += 1; env[x['tag']] = x.get('env'); secs[k] += x.get('secs', 0)
    print(d)
    for k in sorted(cnt): print(' ', k, cnt[k], round(secs[k] / max(1, cnt[k]), 1))
    for t in ('m1', 'gb1t1', 'gb2t1', 'v2t2', 'sv3B', 'gap_ch', 'fx'):
        if t in env: print(' ENV', t, env[t])
