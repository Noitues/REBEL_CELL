"""M9 re-tune configs on ALL (every round-7 change): home hit by band, Rack Schematics, sealed B a STREET (option). python mk9b.py -> cfg9b.json"""
import sys, json
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M9')
import mk9
L = mk9.all_lev(); CF = mk9.C4CFG
T = {'A': [7, 13, 17, 33, 40], 'B': [8, 15, 20, 36, 44], 'C': [10, 18, 24, 40, 46]}
RK8 = {'1': 10, '2': 16, '3': 26, '4': 46}
C = [mk9.cfg('R_A', dict(L, home_table=T['A']), CF), mk9.cfg('R_B', dict(L, home_table=T['B']), CF), mk9.cfg('R_C', dict(L, home_table=T['C']), CF),
     mk9.cfg('R_B_rack80', dict(L, home_table=T['B']), dict(CF, RACK_SCH=RK8)), mk9.cfg('R_C_bstreet', dict(L, home_table=T['C'], b_street=True), CF)]
for t in ('B', 'C'):
    for sp, keep in (('sp25', 0.75), ('sp75', 0.25)): C.append(mk9.cfg('R_%s_%s' % (t, sp), dict(L, home_table=T[t]), CF, modes=['plan'], keep=keep))
json.dump(C, open('D:/rc_tmp/combat_concepts/D4_M9/cfg9b.json', 'w'), indent=1); print(len(C))
