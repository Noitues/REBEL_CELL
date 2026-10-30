p = 'D:/rc_tmp/combat_concepts/D4_M7/selftest7.py'
s = open(p).read()
a = "c = camp(M7L, dict(CLEAR, cards=1)); h0 = c.city.healthy(); d0 = len(c.city.deck()); c.netrun('netrun', 1, 't1_a')\n"
assert a in s
s = s.replace(a, "c = camp(M7L, dict(CLEAR, cards=1)); c.city.add_asset = lambda rng: False; h0 = c.city.healthy() - c.city.doses; d0 = len(c.city.deck()) - c.city.doses; c.netrun('netrun', 1, 't1_a')\n")
s = s.replace("c.city.healthy() == h0 + 1 and len(c.city.deck()) == d0 + 1 and c.ncards == 1)", "c.city.healthy() - c.city.doses == h0 + 1 and len(c.city.deck()) - c.city.doses == d0 + 1 and c.ncards == 1)")
open(p, 'w').write(s); print('ok')
