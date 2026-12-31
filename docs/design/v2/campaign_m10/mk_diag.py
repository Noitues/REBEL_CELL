"""M7 diagnostics: which change removes the campaign loss. python mk_diag.py -> cfg_diag.json"""
import json
C = json.load(open('D:/rc_tmp/combat_concepts/D4_M7/cfg_m7.json'))
d = {c['name']: c for c in C}
BP7 = {'0': 0.7255, '1': 0.5659, '2': 0.4465}
out = []
for nm in ('B6_pools', 'ALL_mix'):
    c = dict(d[nm]); c['name'] = nm + '_BP7'; c['bp'] = BP7; out.append(c)          # new pools in netruns, the M6 breach odds
c = dict(d['ALL_mix']); c['name'] = 'ALL_mix_oldpools'; c['m7'] = False; c['bp'] = BP7; out.append(c)     # rules a-c on the E12b pools and the M6 breach odds
c = dict(d['B6_M6base']); c['name'] = 'B6_newBP'; c['bp'] = d['B6_pools']['bp']; out.append(c)        # old netrun pools, the new breach odds only
json.dump(out, open('D:/rc_tmp/combat_concepts/D4_M7/cfg_diag.json', 'w'))
