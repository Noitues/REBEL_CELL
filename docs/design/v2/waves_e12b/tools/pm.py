"""pool means: python tools/pm.py -> tag policy node n mean(% of 30)"""
import json, glob, statistics as stt
P = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_E12b/pools/*.jsonl'):
    for l in open(fn):
        x = json.loads(l); P.setdefault((x['tag'], x['policy'], x['node']), []).append(x['lost'])
for k in sorted(P): print(*k, len(P[k]), round(100 * stt.mean(P[k]) / 30, 1), sep='\t')
