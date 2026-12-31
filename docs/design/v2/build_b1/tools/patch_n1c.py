"""N1 patch C: the tier table values (task 4) in sim.py; netrun2 regime 'two' (Heat 50 / ICE 7: Adjuster in 2 of 3 Routers)."""
p = 'D:/rc_tmp/combat_concepts/D4_N1/sim.py'
s = open(p, encoding='utf-8').read()
a = "TIER_TABLE = {1: {}, 2: {}, 3: {}, 4: {}}"
b = """TIER_TABLE = {1: {},                                                                      # T1 = E11 (normal climax 2 units / width 4; waves of 2 / width 4)
              2: {'E_NODEN': '0,0,10,3,6,0'},                                             # T2: normal climax 3 units / width 6 (no Ring)
              3: {'E_NODEN': '0,0,10,3,6,0', 'E_WU': '3', 'E_WMAX': '5'},                 # T3: + waves of 3 units / width 5 (every node)
              4: {'E_NODEN': '0,0,10,3,6,0', 'E_WU': '3', 'E_WMAX': '6'}}                 # T4: + waves of 3 units / full ring (every node)"""
assert s.count(a) == 1; s = s.replace(a, b); open(p, 'w', encoding='utf-8').write(s)
p = 'D:/rc_tmp/combat_concepts/D4_N1/netrun2.py'
s = open(p, encoding='utf-8').read()
for a, b in [("def gen_map(seed, tier=1, elite_pct=0.0, adj_third=False):", "def gen_map(seed, tier=1, elite_pct=0.0, adj_third=False, adj_p=1.0 / 3.0):"),
             ("        for x in l: x['adj'] = (r.random() < 1.0 / 3.0) if adj_third else True", "        for x in l: x['adj'] = (r.random() < adj_p) if adj_third else True"),
             ("    if regime == 'third': return kind != 'R' or flag", "    if regime in ('third', 'two'): return kind != 'R' or flag      # 'two': Heat 50 / ICE 7, the map flags 2 of 3 Routers")]:
    assert s.count(a) == 1, a; s = s.replace(a, b)
open(p, 'w', encoding='utf-8').write(s)
p = 'D:/rc_tmp/combat_concepts/D4_N1/report.py'
s = open(p, encoding='utf-8').read()
for a, b in [("        L = nr.gen_map(s, tier, adj_third=regime == 'third')", "        L = nr.gen_map(s, tier, adj_third=regime in ('third', 'two'), adj_p=2 / 3 if regime == 'two' else 1 / 3)"),
             ("            a = stt.mean(pools['N']); b = stt.mean(pools['N-']); mu[k] = b if regime == 'big' else a / 3 + 2 * b / 3",
              "            a = stt.mean(pools['N']); b = stt.mean(pools['N-']); mu[k] = b if regime == 'big' else (a / 3 + 2 * b / 3 if regime == 'third' else 2 * a / 3 + b / 3)"),
             ("        elif k == 'R' and regime in ('big', 'third'):", "        elif k == 'R' and regime in ('big', 'third', 'two'):")]:
    assert s.count(a) == 1, a; s = s.replace(a, b)
open(p, 'w', encoding='utf-8').write(s); print('ok')
