p = 'D:/rc_tmp/combat_concepts/D4_M7/t/sim.py'
s = open(p).read()
a = "T2EX = set(x for x in E('E_T2EX', '').split(',') if x)        # E12b: nodes where trig2 still allows a ring +1 Trigger (Rack exemption)\n"
assert a in s
s = s.replace(a, a + "TADJ = E('E_TADJ', '0') == '1'      # M7: under trig2 a Trigger also reaches ring +1 while the Adjuster is on the board (alive), at any node\n\n\ndef trig_rings(st):\n    \"\"\"rings a Trigger can fire (E12 trig2: ring +2 only; E12b exemption nodes and, M7 E_TADJ, a live Adjuster add ring +1)\"\"\"\n    if 'trig2' not in E12 or st['node'] in T2EX: return (1, 2)\n    if TADJ and st['adj']['hp'] > 0 and not st.get('noadj'): return (1, 2)\n    return (2,)\n")
b = "if d in ((2,) if ('trig2' in E12 and st['node'] not in T2EX) else (1, 2)) for u"
assert b in s
s = s.replace(b, "if d in trig_rings(st) for u")
open(p, 'w').write(s)
print('ok')
