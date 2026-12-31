import json
from mk8 import cfg, ALL
import breach8
T = breach8.table(); P = {'PLAN': [5, 4, 2]}
F = {'F1': dict(home_table=None, known_plus=1, clean_max_down=1), 'F4': dict(home_table=None, known_plus=2, clean_max_down=1)}
C = []
for bk in ('wh|core1.25|f8', 'wh|core1.00|f7'):
    bp = {str(k): v for k, v in T[bk].items()}
    for n, lev in F.items():
        for sp, keep, modes in (('sp50', 0.5, None), ('sp25', 0.75, ['plan']), ('sp75', 0.25, ['plan'])):
            d = cfg('%s_%s_%s' % (n, bk.replace('|', '_').replace('.', ''), sp), bp=bp, keep=keep, modes=modes, lever=dict(ALL, **lev)); d['cfg'].update(P); C.append(d)
json.dump(C, open('cfg8j.json', 'w'))
