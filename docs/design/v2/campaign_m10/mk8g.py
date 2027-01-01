import json
from mk8d import mk
P = {'PLAN': [5, 4, 2]}
def m(n, **lev): return mk(n, lev, P)
C = [m('G1_k1_le1_h150', known_plus=1, clean_max_down=1, home_mult=1.5), m('G2_k1_h150', known_plus=1, home_mult=1.5), m('G3_k1_le1_h180', known_plus=1, clean_max_down=1, home_mult=1.8),
     m('G4_k2', known_plus=2), m('G5_k1_h180', known_plus=1, home_mult=1.8), m('G6_k2_h150', known_plus=2, home_mult=1.5), m('G7_k2_le1', known_plus=2, clean_max_down=1),
     m('G8_k2_le1_h150', known_plus=2, clean_max_down=1, home_mult=1.5), m('G9_k1_le1_h125', known_plus=1, clean_max_down=1, home_mult=1.25)]
json.dump(C, open('cfg8g.json', 'w'))
