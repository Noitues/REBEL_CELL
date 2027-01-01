p='D:/rc_tmp/combat_concepts/D4_B1/tools/selftest_b1.py'; s=open(p).read()
a="""            if len(soaked) == 1 and fs0 > 0:"""
b="""            one_landing = len(soaked) == 1 and sum(1 for x in st['elog'] if x[0] == 'hit' and x[3] == soaked[0][3]) == 1
            if one_landing and fs0 > 0:"""
assert a in s; s=s.replace(a,b); open(p,'w').write(s); print('ok')
