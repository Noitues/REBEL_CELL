p='D:/rc_tmp/combat_concepts/D4_B1/tools/selftest_b1.py'; s=open(p).read()
a="""                if d[sim.slice_at(pre, e[3])] != e[15] or sum(d) != e[15] or p2['taken'] != st['taken']:"""
b="""                e2 = next(x for x in p2['elog'] if x[0] == 'hit' and x[14] == e[14] and x[1] == e[1])
                want = e[15] - (e[8] - e2[8])          # the soaked pips stay on the slice, less any Worm wear they now absorb
                if d[sim.slice_at(pre, e[3])] != want or sum(d) != want or p2['taken'] != st['taken']:"""
assert a in s; s=s.replace(a,b); open(p,'w').write(s); print('ok')
