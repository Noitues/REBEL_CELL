p = 'D:/rc_tmp/combat_concepts/D4_M7/combat_report.py'
s = open(p).read()
a = "lambda x, n=n: x.get('adjdmg', x['adjmx'] if x.get('adjkill') else 0) >= n if 'adjdmg' in x else None"
assert a in s
s = s.replace(a, "lambda x, n=n: x.get('adjdmg', 0) >= n"); open(p, 'w').write(s); print('ok')
