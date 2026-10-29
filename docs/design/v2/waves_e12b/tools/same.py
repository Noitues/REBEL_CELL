"""check two pools are seed-for-seed identical: python tools/same.py TAG1 POL NODE1 TAG2 NODE2"""
import sys, json, glob
P = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_E12b/pools/*.jsonl'):
    for l in open(fn):
        x = json.loads(l); P.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = (x['lost'], x['cards'])
a = P[(sys.argv[1], sys.argv[2], sys.argv[3])]; b = P[(sys.argv[4], sys.argv[2], sys.argv[5])]
S = sorted(set(a) & set(b)); print('seeds', len(S), 'identical', sum(a[s] == b[s] for s in S))
