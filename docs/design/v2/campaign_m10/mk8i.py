import json
from mk8d import mk
from mk8 import cfg, ALL
import breach8
T = breach8.table(); bp = {str(k): v for k, v in T['h12|core1.25|f8'].items()}
P = {'PLAN': [5, 4, 2]}
F = {'F1_k1_le1': dict(home_table=None, known_plus=1, clean_max_down=1), 'F2_k1_le1_h125': dict(home_table=None, known_plus=1, clean_max_down=1, home_mult=1.25),
     'F3_k2': dict(home_table=None, known_plus=2), 'F4_k2_le1': dict(home_table=None, known_plus=2, clean_max_down=1)}
C = []
for n, lev in F.items():
    for sp, keep, modes in (('sp50', 0.5, None), ('sp25', 0.75, ['plan']), ('sp75', 0.25, ['plan'])):
        d = cfg('%s_%s' % (n, sp), bp=bp, keep=keep, modes=modes, lever=dict(ALL, **lev)); d['cfg'].update(P); C.append(d)
json.dump(C, open('cfg8i.json', 'w'))
