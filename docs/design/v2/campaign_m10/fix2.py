p='D:/rc_tmp/combat_concepts/D4_M9/selftest9.py'; s=open(p).read()
a="chk('(1) no lever: only the first owned Site of each line is a placement (no t1_b N)', ('t1_b', 'N') not in c0.targets(kn, ca) and ('t1_b', 'D') in c0.targets(kn, ca))"
b="chk('(1) no lever: only the first owned Site of each line is a placement (t2_breach D for ROUTE b; t1_b, its last owned Site, is not)', ('t2_breach', 'D') in c0.targets(kn, ca) and not any(x[0] == 't1_b' for x in c0.targets(kn, ca)))"
assert s.count(a)==1; open(p,'w').write(s.replace(a,b))
