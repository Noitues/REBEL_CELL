import json
from mk8 import cfg, ALL
import breach8
T = breach8.table()
F = {'X_top43': ('wh|core1.00|f7', dict(home_table=[5, 10, 13, 25, 43])), 'Y_le1_29_35': ('wh|core1.00|f7', dict(clean_max_down=1, home_table=[5, 10, 13, 29, 35])),
     'Z_le1_top43': ('wh|core1.00|f7', dict(clean_max_down=1, home_table=[5, 10, 13, 25, 43])), 'W_core125_top43': ('wh|core1.25|f7', dict(home_table=[5, 10, 13, 25, 43])),
     'V_a_c_top43_P542': ('w6|core1.00|f8', dict(home_table=[5, 10, 13, 25, 43]))}
C = []
for n, (bk, lev) in F.items():
    bp = {str(k): v for k, v in T[bk].items()}
    for sp, keep, modes in (('sp50', 0.5, None), ('sp25', 0.75, ['plan']), ('sp75', 0.25, ['plan'])):
        d = cfg('%s_%s' % (n, sp), bp=bp, keep=keep, modes=modes, lever=dict(ALL, **lev))
        if n.startswith('V_'): d['cfg']['PLAN'] = [5, 4, 2]
        C.append(d)
json.dump(C, open('cfg8n.json', 'w'))
