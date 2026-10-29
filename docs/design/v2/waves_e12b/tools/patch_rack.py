"""E12b patch: Rack levers. E_T2EX = nodes where a Trigger may still fire ring +1 under trig2 (comma list of 'N','E','K','R'; default none);
node 'K' = the layer-4 Rack (plays the Elite lineup, same draws as 'E', so only the exemption can tell them apart); E_KRACK = its node spec (default = ELITE)."""
p = 'D:/rc_tmp/combat_concepts/D4_E12b/sim.py'
s = open(p, encoding='utf-8').read()
def rep(a, b, n=1):
    global s
    assert s.count(a) == n, (a, s.count(a)); s = s.replace(a, b)
rep("""RACK = _node(E('E_RACK', '1,0,10,3,6,30'))      # Server Rack (the last node, elite strength): the Elite plus one extra wave
""", """RACK = _node(E('E_RACK', '1,0,10,3,6,30'))      # Server Rack (the last node, elite strength): the Elite plus one extra wave
KRACK = _node(E('E_KRACK', E('E_ELITE', '0,0,10,3,6,30')))   # E12b: the layer-4 Rack (map 'K'); default = the Elite lineup
T2EX = set(x for x in E('E_T2EX', '').split(',') if x)        # E12b: nodes where trig2 still allows a ring +1 Trigger (Rack exemption)
""")
rep("""    if node == 'R': return RACK
""", """    if node == 'R': return RACK
    if node == 'K': return KRACK
""")
rep("""if d in ((2,) if 'trig2' in E12 else (1, 2))""", """if d in ((2,) if ('trig2' in E12 and st['node'] not in T2EX) else (1, 2))""")
open(p, 'w', encoding='utf-8').write(s); print('ok')
