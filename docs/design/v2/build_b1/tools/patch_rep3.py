p = 'D:/rc_tmp/combat_concepts/D4_N1/report.py'
s = open(p, encoding='utf-8').read()
a = "fights_left=round(sum(sum(1 for f in r['fights'] if f[0] != 'K') - sum(1 for f in r['fights'][:[x[0] for x in r['fights']].index('K')]) for r in X) / max(1, len(X)), 2))"
b = "fights_left=round(sum(len(r['fights']) - 1 - [x[0] for x in r['fights']].index('K') for r in X) / max(1, len(X)), 2),\n                                               died=round(100 * sum(r['died'] for r in X) / len(X)) if X else None)"
assert s.count(a) == 1; s = s.replace(a, b); open(p, 'w', encoding='utf-8').write(s); print('ok')
