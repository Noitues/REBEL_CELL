"""M10b softening checks on the chip-free pick Q_cl5_Y. python mk10f.py -> cfg10f.json"""
import sys, json
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M10')
from mk10 import c
from mk10e import Q, QCF, T, GOD
Q5 = dict(Q, city_lost_n=5, wound='fall')
C = [c('Q5w_Y', dict(Q5, home_table=T['Y']), QCF), c('Q5w_B', dict(Q5, home_table=[8, 15, 20, 36, 44]), QCF),
     c('Q5w_Y_432', dict(Q5, home_table=T['Y']), dict(QCF, PLAN=[4, 3, 2])), c('Q5w_Y_nocore', dict(Q5, home_table=T['Y'], core_retal=None), QCF),
     c('Q5w_Y_godot', dict(Q5, home_table=T['Y']), dict(QCF, POOL_MULT=GOD)), c('Q5w_B_godot', dict(Q5, home_table=[8, 15, 20, 36, 44]), dict(QCF, POOL_MULT=GOD))]
json.dump(C, open('D:/rc_tmp/combat_concepts/D4_M10/cfg10f.json', 'w'), indent=1); print(len(C))
