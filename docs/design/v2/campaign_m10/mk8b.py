import json, sys
sys.argv = ['x']
from mk8 import cfg
import breach8
T = breach8.table()
def bpf(key): return {str(k): v for k, v in T[key].items()}
C = []
for key in T:
    if key.startswith('m7') and key not in ('m7|core1.25|f8',): continue
    nm = key.replace('|', '_').replace('.', '')
    C.append(cfg(nm + '_sp50', bp=bpf(key)))
    C.append(cfg(nm + '_sp25', bp=bpf(key), keep=0.75, modes=['plan']))
    C.append(cfg(nm + '_sp75', bp=bpf(key), keep=0.25, modes=['plan']))
json.dump(C, open('cfg8b.json', 'w'))
print([c['name'] for c in C])
