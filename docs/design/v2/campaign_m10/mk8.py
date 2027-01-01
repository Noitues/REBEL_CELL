"""M8 configs. python mk8.py -> cfg8a.json (baseline with capacity rule)"""
import json
B = json.load(open('D:/rc_tmp/combat_concepts/D4_M7/breach7.json'))
bp0 = {str(k): B['new|%d|p0.5|s0' % k] for k in (0, 1, 2)}
def rack(m): return {str(k): int(round(v * m)) for k, v in {1: 10, 2: 17, 3: 29, 4: 50}.items()}
F2 = {'fall': 'F2', 'clean_rule': 'le2'}
ALL = dict(F2, home_noinf=True, rank_top=True, rank_sockets=True, pick='mix')
BASE = {'PLAN': [4, 3, 2], 'RACK_SCH': rack(1.15), 'COOL_AMT': 10, 'CYC_KEEP': 0.5}
def cfg(name, bp=bp0, rk=1.15, keep=0.5, modes=None, cap=2, lever=ALL):
    d = dict(name=name, lever_set=lever, cfg=dict(BASE, RACK_SCH=rack(rk), CYC_KEEP=keep), kchip_p=1.0, chip_p=1.0, m7=True, bp=bp, capbase=cap)
    if modes: d['modes'] = modes
    return d
if __name__ == '__main__':
    C = [cfg('CAP_sp50'), cfg('CAP_sp25', keep=0.75, modes=['plan']), cfg('CAP_sp75', keep=0.25, modes=['plan']),
         cfg('CAP_nosock', lever=dict(ALL, rank_sockets=False)), cfg('CAP_R10', rk=1.0, modes=['plan'])]
    json.dump(C, open('cfg8a.json', 'w'))
