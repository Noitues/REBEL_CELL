import json
from mk8d import mk
P = {'PLAN': [5, 4, 2]}
C = [mk('Q_base', None, P)]
for hm in (1.25, 1.5, 1.6, 1.7, 1.8): C.append(mk('Q_hm%.2f' % hm, {'home_mult': hm}, P))
C.append(mk('Q_hm1.25_le1', {'home_mult': 1.25, 'clean_max_down': 1}, P)); C.append(mk('Q_hm1.25_known1', {'home_mult': 1.25, 'known_plus': 1}, P))
C.append(mk('Q_le1_known1', {'clean_max_down': 1, 'known_plus': 1}, P)); C.append(mk('Q_le1', {'clean_max_down': 1}, P)); C.append(mk('Q_known1', {'known_plus': 1}, P))
json.dump(C, open('cfg8f.json', 'w'))
