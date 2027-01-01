"""M7 campaign configs (task 3, 6): python mk_cfg.py -> cfg_m7.json, cfg_rack.json. Breach odds from breach7.json (the new pools)."""
import json
B = json.load(open('D:/rc_tmp/combat_concepts/D4_M7/breach7.json'))
bp = lambda p, s: {str(k): B['new|%d|p%.1f|s%d' % (k, p, s)] for k in (0, 1, 2)}
def rack(m): return {str(k): int(round(v * m)) for k, v in {1: 10, 2: 17, 3: 29, 4: 50}.items()}
F2 = {'fall': 'F2', 'clean_rule': 'le2'}
BASE = {'PLAN': [4, 3, 2], 'RACK_SCH': rack(1.15), 'COOL_AMT': 10, 'CYC_KEEP': 0.5}
ALL = dict(F2, home_noinf=True, rank_top=True, rank_sockets=True)
C = [dict(name='B6_M6base', lever_set=dict(F2), cfg=BASE, kchip_p=1.0),                                   # M6 baseline (old pools, Elite chip p 0.5, BP7)
     dict(name='B6_pools', lever_set=dict(F2), cfg=BASE, kchip_p=1.0, m7=True, bp=bp(0.5, 0)),            # (d) only
     dict(name='R_b_noinf', lever_set=dict(F2, home_noinf=True), cfg=BASE, kchip_p=1.0, m7=True, bp=bp(0.5, 0)),
     dict(name='R_c_rank', lever_set=dict(F2, rank_top=True, rank_sockets=True), cfg=BASE, kchip_p=1.0, m7=True, bp=bp(0.5, 2)),
     dict(name='R_c_ranktop_only', lever_set=dict(F2, rank_top=True), cfg=BASE, kchip_p=1.0, m7=True, bp=bp(0.5, 0)),
     dict(name='R_a_mix', lever_set=dict(F2, pick='mix'), cfg=BASE, kchip_p=1.0, chip_p=1.0, m7=True, bp=bp(1.0, 0)),
     dict(name='ALL_mix', lever_set=dict(ALL, pick='mix'), cfg=BASE, kchip_p=1.0, chip_p=1.0, m7=True, bp=bp(1.0, 2)),
     dict(name='ALL_chip', lever_set=dict(ALL, pick='chip'), cfg=BASE, kchip_p=1.0, chip_p=1.0, m7=True, bp=bp(1.0, 2)),
     dict(name='ALL_card', lever_set=dict(ALL, pick='card'), cfg=BASE, kchip_p=1.0, chip_p=1.0, m7=True, bp=bp(1.0, 2)),
     dict(name='ALL_cardD', lever_set=dict(ALL, pick='card', card_kind='D'), cfg=BASE, kchip_p=1.0, chip_p=1.0, m7=True, bp=bp(1.0, 2)),
     dict(name='ALL_mix_nosockBP', lever_set=dict(ALL, pick='mix'), cfg=BASE, kchip_p=1.0, chip_p=1.0, m7=True, bp=bp(1.0, 0))]   # sockets in netruns but not at the breach
json.dump(C, open('D:/rc_tmp/combat_concepts/D4_M7/cfg_m7.json', 'w'))
R = []
for m in (1.0, 1.15, 1.3):
    for sp, kp in (('sp50', 0.5), ('sp25', 0.75), ('sp75', 0.25)):
        R.append(dict(name='K_x%.2f_%s' % (m, sp), lever_set=dict(ALL, pick='mix'), cfg=dict(BASE, RACK_SCH=rack(m), CYC_KEEP=kp), kchip_p=1.0, chip_p=1.0, m7=True, bp=bp(1.0, 2),
                      modes=['careful', 'plan', 'hungry'] if sp == 'sp50' else ['plan']))
json.dump(R, open('D:/rc_tmp/combat_concepts/D4_M7/cfg_rack.json', 'w'))
print(bp(0.5, 0), bp(1.0, 2))
