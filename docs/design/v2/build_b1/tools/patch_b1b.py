"""B1 patch b: a Bug that a hand-built test hand holds is inert (COST 0, no action). Real play never puts a Bug in hand (start_turn exhausts it)."""
P = 'D:/rc_tmp/combat_concepts/D4_B1/sim.py'; s = open(P).read()
a = "'Trigger': int(E('E_CTRIG', 1)), 'Hold': int(E('E_CHOLD', 0)), 'Brace': int(E('E_CBRACE', 1))}"
assert s.count(a) == 1; s = s.replace(a, a[:-1] + ", 'Bug': 0}"); open(P, 'w').write(s); print('ok')
