p='D:/rc_tmp/combat_concepts/D4_B1/b1_report.py'; s=open(p).read()
a="('c1t4', 4, 30, '1 chip (BURST +1 shot) only'),"
b="('c1t4', 4, 30, '1 chip (BURST +1 shot) only'), ('c2t4', 4, 30, '2 chips (both BURSTs +1 shot) only'), ('c2d1t2', 2, 31, '2 chips (both BURSTs +1 shot) + FREE SOAK x1 + Rank 1 (31)'),"
assert s.count(a)==1; s=s.replace(a,b); open(p,'w').write(s); print('ok')
