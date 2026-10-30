import json, sys
from mk8 import cfg
import breach8
T = breach8.table()
bpf = lambda key: {str(k): v for k, v in T[key].items()}
C = []
for nm, key in (('d_T3only', 'm7|core1.00|f7'), ('d_core100_f7', 'h12|core1.00|f7'), ('d_core125_f8', 'h12|core1.25|f8')):
    C += [cfg(nm + '_sp50', bp=bpf(key)), cfg(nm + '_sp25', bp=bpf(key), keep=0.75, modes=['plan']), cfg(nm + '_sp75', bp=bpf(key), keep=0.25, modes=['plan'])]
json.dump(C, open('cfg8c.json', 'w'))
