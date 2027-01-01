import json
from mk8 import cfg, ALL
import breach8
T = breach8.table(); bp = {str(k): v for k, v in T['wh|core1.00|f7'].items()}
C = []
for nm, lev in (('le1', dict(clean_max_down=1)), ('k1', dict(known_plus=1)), ('k1_le1', dict(known_plus=1, clean_max_down=1)), ('k2', dict(known_plus=2)), ('le1_t29', dict(clean_max_down=1, home_table=[5, 10, 13, 29, 29])), ('le1_t35', dict(clean_max_down=1, home_table=[5, 10, 13, 29, 35])), ('t29_29', dict(home_table=[5, 10, 13, 29, 29])), ('le0', dict(clean_max_down=0))):
    C.append(cfg('M_' + nm, bp=bp, modes=['plan'], lever=dict(ALL, **lev)))
json.dump(C, open('cfg8m.json', 'w'))
