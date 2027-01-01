import json, sys
from mk8 import cfg, ALL
import breach8
T = breach8.table()
which = sys.argv[1]
bks = {'a': ['w6|core1.00|f8', 'w6|core1.00|f7'], 'd': ['wh|core1.00|f7', 'wh|core1.25|f7']}[which]
LV = {'M7tbl': {}, 'orig': dict(home_table=None)}
C = []
for bk in bks:
    bp = {str(k): v for k, v in T[bk].items()}
    for ln, lev in LV.items():
        for pl in ((4, 3, 2), (5, 4, 2)):
            d = cfg('%s_%s_%s_P%s%s%s' % ((which, bk.replace('|', '_').replace('.', ''), ln) + pl), bp=bp, modes=['plan'], lever=dict(ALL, **lev)); d['cfg']['PLAN'] = list(pl); C.append(d)
json.dump(C, open('cfg8k%s.json' % which, 'w'))
