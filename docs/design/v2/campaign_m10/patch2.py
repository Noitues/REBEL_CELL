p = 'D:/rc_tmp/combat_concepts/D4_M7/t/fast.py'
s = open(p).read()
a = "    return dict(seed=seed, win=win, turns=turns, hp=st['hp'], nturns=len(turns), adjkill=not sim.adj_alive(st),"
assert a in s
s = s.replace(a, "    return dict(seed=seed, win=win, turns=turns, hp=st['hp'], nturns=len(turns), adjkill=not sim.adj_alive(st), adjdmg=st['adj']['mx'] - max(0, st['adj']['hp']), adjmx=st['adj']['mx'],")
open(p, 'w').write(s)
p = 'D:/rc_tmp/combat_concepts/D4_M7/t/fights_ch.py'
s = open(p).read()
a = "interf=f['interf'], chosen=f['chosen'],"
assert a in s
s = s.replace(a, "interf=f['interf'], chosen=f['chosen'], adjdmg=f['adjdmg'], adjmx=f['adjmx'], trig=f['use'].get('trig_kill', 0), bugs=f['use'].get('bugs', 0), sets=sum(fast.SETSTAT), cards=[t['cards'] for t in f['turns']],")
open(p, 'w').write(s)
print('ok')
