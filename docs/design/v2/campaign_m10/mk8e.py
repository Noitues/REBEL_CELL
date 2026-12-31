import json
from mk8d import mk
C = []
for pl in ((4, 3, 2), (5, 4, 2), (5, 5, 3)):
    for hm in (1.5, 2.0):
        C.append(mk('P%s%s%s_hm%.1f' % (pl + (hm,)), {'home_mult': hm}, {'PLAN': list(pl)}))
json.dump(C, open('cfg8e.json', 'w'))
