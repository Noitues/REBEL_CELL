import json
from mk8 import cfg, ALL
import breach8
T = breach8.table(); bp = {str(k): v for k, v in T['wh|core1.00|f7'].items()}
C = []
for nm, tb in (('t25_25', [5, 10, 13, 25, 25]), ('t29_25', [5, 10, 13, 29, 25]), ('t25_35', [5, 10, 13, 25, 35]), ('t29_35', [5, 10, 13, 29, 35]), ('t29_43', [5, 10, 13, 29, 43]), ('t25_43', [5, 10, 13, 25, 43])):
    d = cfg('L_' + nm, bp=bp, modes=['plan'], lever=dict(ALL, home_table=tb)); C.append(d)
json.dump(C, open('cfg8l.json', 'w'))
