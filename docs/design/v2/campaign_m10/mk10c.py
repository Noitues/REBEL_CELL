"""M10 batch c: the package (P2) and its re-tune. python mk10c.py -> cfg10c.json"""
import sys, json
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M10')
from mk10 import c
CUTS = dict(cool=None, deal_next=None, wound=None, proxy=None)
P2 = dict(CUTS, safe_wild=True, rank_choice='role2', city_lost_n=3, clean_first=True, core_retal='retry')
PCF = dict(SOCKET_CHIP=True, BOTH=True, ELITE_SCH=4, K_SCH=6, CORE_DMG=50)
REV = dict(reveal='flawEK', rack_reveal=True)
T = {'B': [8, 15, 20, 36, 44], 'X': [10, 18, 24, 42, 46], 'Y': [12, 20, 26, 44, 48]}
C = [c('P2_B', dict(P2, home_table=T['B']), PCF), c('P2_X', dict(P2, home_table=T['X']), PCF), c('P2_Y', dict(P2, home_table=T['Y']), PCF),
     c('P2_X_542', dict(P2, home_table=T['X']), dict(PCF, PLAN=[5, 4, 2])), c('P2_Y_542', dict(P2, home_table=T['Y']), dict(PCF, PLAN=[5, 4, 2])),
     c('P2rev_Y_542', dict(P2, home_table=T['Y'], **REV), dict(PCF, PLAN=[5, 4, 2])), c('P2_Y_642', dict(P2, home_table=T['Y']), dict(PCF, PLAN=[6, 4, 2]))]
json.dump(C, open('D:/rc_tmp/combat_concepts/D4_M10/cfg10c.json', 'w'), indent=1); print(len(C))
GOD = {'N': 0.791, 'N-': 0.854, 'E': 0.89, 'K': 0.89, 'R': 1.0}      # Hold-less fold re-anchored on the port's Godot bots (Elite 14.6 / 16.4, Rack 26.0 / 25.8)
C.append(c('P2_Y_542_godot', dict(P2, home_table=T['Y']), dict(PCF, PLAN=[5, 4, 2], POOL_MULT=GOD)))
C.append(c('BASE_godot', None, dict(POOL_MULT=GOD)))
json.dump(C, open('D:/rc_tmp/combat_concepts/D4_M10/cfg10c.json', 'w'), indent=1); print(len(C))
