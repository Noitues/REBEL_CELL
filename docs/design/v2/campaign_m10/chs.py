import json
R = json.load(open('D:/rc_tmp/combat_concepts/D4_M7/combat_report.json'))['challenges']
for k in R['greedy']:
    print('%-10s' % k, ' '.join('%s %5s %s' % (p[0], R[p][k][0], R[p][k][1]) for p in ('greedy', 'look', 'novice')))
