"""chosen rule gap by seed block (heterogeneity check)"""
import json, statistics as stt
P = {}
for l in open('D:/rc_tmp/combat_concepts/D4_E12b/pools/gap_ch.jsonl'):
    x = json.loads(l); P.setdefault(x['policy'], {})[x['seed']] = x['lost']
for a, b in ((1, 20), (21, 40), (41, 70), (1, 70)):
    d = [P['look'][s] - P['look3'][s] for s in range(a, b + 1)]; g = [P['greedy'][s] - P['look'][s] for s in range(a, b + 1)]
    print(a, b, 'L2-L3 pp', round(100 * stt.mean(d) / 30, 2), 'se', round(100 * stt.stdev(d) / len(d) ** .5 / 30, 2), '| G-L2 pp', round(100 * stt.mean(g) / 30, 2), 'se', round(100 * stt.stdev(g) / len(g) ** .5 / 30, 2))
