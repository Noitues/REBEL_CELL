import json
from mk8d import mk
P = {'PLAN': [5, 4, 2]}
def m(n, **lev): return mk(n, lev, P)
C = [m('H1_orig', home_table=None), m('H2_orig_k1', home_table=None, known_plus=1), m('H3_orig_k1_le1', home_table=None, known_plus=1, clean_max_down=1), m('H4_orig_le1', home_table=None, clean_max_down=1),
     m('H5_orig_k2', home_table=None, known_plus=2), m('H6_t29_k1_le1', home_table=[5, 10, 13, 29, 29], known_plus=1, clean_max_down=1), m('H7_t8_15_20_38', home_table=[8, 15, 20, 38, 38]),
     m('H8_t8_15_20_38_k1', home_table=[8, 15, 20, 38, 38], known_plus=1)]
json.dump(C, open('cfg8h.json', 'w'))
