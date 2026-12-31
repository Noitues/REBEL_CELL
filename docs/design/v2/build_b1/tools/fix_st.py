p='D:/rc_tmp/combat_concepts/D4_B1/tools/selftest_b1.py'; s=open(p).read()
a="""                for e in s2['elog']:
                    if e[0] == 'hit' and e[0] and e[15] > 0 and pre.get('fsoak', 0) > 0 and pre['fsoak'] - s2['fsoak'] > 0:
                        nfree += 1
"""
assert a in s; s=s.replace(a,"                nfree += s2['use']['free_soak'] - pre['use']['free_soak']\n"); open(p,'w').write(s)
