p='D:/rc_tmp/combat_concepts/D4_M9/selftest9.py'; s=open(p).read()
a="chk('(1) no lever: no gate placements beyond the first owned Site', RD.City().__class__({}).targets.__func__ is RD.City.targets and len(RD.City({}).targets(kn, ca)) <= len(tg))"
b="c0 = RD.City({}); c0.owned = dict(own)\nchk('(1) no lever: only the first owned Site of each line is a placement (no t1_b N)', ('t1_b', 'N') not in c0.targets(kn, ca) and ('t1_b', 'D') in c0.targets(kn, ca))"
assert s.count(a)==1; open(p,'w').write(s.replace(a,b))
