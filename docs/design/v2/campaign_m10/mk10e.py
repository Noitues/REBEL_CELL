"""M10b confirm: the package as it can ship now (no Waves Firmware chips): Elite / layer-4 Rack offers give the typed defense card only
(pick 'card'), sockets carry no chip, no Elite Schematics; rank menu socket / refit / station played by the M9 'role' policy. python mk10e.py -> cfg10e.json"""
import sys, json
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M10')
from mk10 import c
CUTS = dict(cool=None, deal_next=None, wound=None, proxy=None)
Q = dict(CUTS, safe_wild=True, rank_choice='role', city_lost_n=4, clean_first=True, core_retal='retry', pick='card')
QCF = dict(CORE_DMG=50, PLAN=[5, 4, 2])
T = {'soft': [10, 18, 24, 42, 46], 'Y': [12, 20, 26, 44, 48], 'hard': [14, 23, 29, 46, 49]}
GOD = {'N': 0.791, 'N-': 0.854, 'E': 0.89, 'K': 0.89, 'R': 1.0}
C = [c('BASE_chipfree', dict(pick='card')),
     c('Q_cl4_soft', dict(Q, home_table=T['soft']), QCF), c('Q_cl4_Y', dict(Q, home_table=T['Y']), QCF), c('Q_cl4_hard', dict(Q, home_table=T['hard']), QCF),
     c('Q_cl5_Y', dict(Q, city_lost_n=5, home_table=T['Y']), QCF), c('Q_cl5_hard', dict(Q, city_lost_n=5, home_table=T['hard']), QCF),
     c('Q_cl4_Y_wound', dict(Q, wound='fall', home_table=T['Y']), QCF),
     c('Q_cl4_Y_godot', dict(Q, home_table=T['Y']), dict(QCF, POOL_MULT=GOD)), c('Q_cl4_hard_godot', dict(Q, home_table=T['hard']), dict(QCF, POOL_MULT=GOD))]
json.dump(C, open('D:/rc_tmp/combat_concepts/D4_M10/cfg10e.json', 'w'), indent=1); print(len(C))
