"""M10 batch d: the package re-tune (P2 restores raid danger by Schematics; P3 = P2 without the wild Safehouse card). python mk10d.py -> cfg10d.json"""
import sys, json
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M10')
from mk10 import c
from mk10c import P2, PCF, T
P3 = {k: v for k, v in P2.items() if k != 'safe_wild'}
NOSCH = dict(PCF, ELITE_SCH=0, K_SCH=0, PLAN=[5, 4, 2])
RK = {'1': 8, '2': 13, '3': 21, '4': 37}
C = [c('P2_Y_542_nosch', dict(P2, home_table=T['Y']), NOSCH), c('P2_Y_542_nosch_rk80', dict(P2, home_table=T['Y']), dict(NOSCH, RACK_SCH=RK)),
     c('P3_B_542', dict(P3, home_table=T['B']), dict(PCF, PLAN=[5, 4, 2])), c('P3_Y_542', dict(P3, home_table=T['Y']), dict(PCF, PLAN=[5, 4, 2]))]
json.dump(C, open('D:/rc_tmp/combat_concepts/D4_M10/cfg10d.json', 'w'), indent=1); print(len(C))
