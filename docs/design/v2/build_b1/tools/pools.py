"""print pool means: python tools/pools.py [tag-substring]"""
import sys, statistics as s
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1')
import netrun2 as nr
P = nr.Pools(); f = sys.argv[1] if len(sys.argv) > 1 else ''
base = {k[1:]: s.mean(v.values()) for k, v in P.d.items() if k[0] == 'base'}
for k, v in sorted(P.d.items()):
    if f in k[0]:
        m = s.mean(v.values()); b = base.get(k[1:])
        print(f'{k[0]:10s} {k[1]:7s} {k[2]:3s} n {len(v):4d} lost {m:5.2f} ({100 * m / 30:4.1f} %) sd {s.pstdev(v.values()):4.2f}' + (f'  x{m / b:4.2f} vs base' if b else ''))
