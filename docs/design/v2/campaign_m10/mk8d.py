import json
from mk8 import cfg, ALL
import breach8
T = breach8.table(); bp = {str(k): v for k, v in T['h12|core1.25|f8'].items()}
def mk(name, lev=None, c=None):
    d = cfg(name, bp=bp, modes=['plan'], lever=dict(ALL, **(lev or {})))
    d['cfg'].update(c or {}); return d
C = [mk('X0_stack'), mk('X1_home_tbl29', {'home_table': [5, 10, 13, 29, 25]}), mk('X2_home_x125', {'home_mult': 1.25}), mk('X3_known1', {'known_plus': 1}),
     mk('X4_clean_le1', {'clean_max_down': 1}), mk('X5_dose3', None, {'DOSE_EVERY': 3}), mk('X6_R15', None, {'R': 15}), mk('X7_home_x15', {'home_mult': 1.5}),
     mk('X8_nocards', {'pick': 'chip'}), mk('X9_cool7', None, {'COOL_AMT': 7})]
json.dump(C, open('cfg8d.json', 'w'))
