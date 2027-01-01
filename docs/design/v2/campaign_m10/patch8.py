p = 'D:/rc_tmp/combat_concepts/D4_M7/t/selftest_m7.py'
s = open(p).read()
a = "                if pv['taken'] != s3['taken'] - st['taken'] if isinstance(pv, dict) and 'taken' in pv else False: ok = False; msgs.append('end preview')\n"
assert a in s
s = s.replace(a, "                if (pv['taken'], pv['hp'], pv['dealt'], pv['wheel']) != (s3['taken'], s3['hp'], s3['dealt'], tuple((w['hp'], w['jam']) for w in s3['wheel'])): ok = False; msgs.append('end preview')\n")
open(p, 'w').write(s); print('ok')
