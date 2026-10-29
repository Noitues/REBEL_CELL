import sys
sys.argv = ['x', '200', '150']
import m1_core as C
C.SPEC['greedy'] = {'N': 'ch', 'N-': 'ch', 'E': 'ch_exall', 'K': 'ch_exall:E', 'R': 'ch_ex'}
import time; t0 = time.time()
import m1_heat as H
b = H.Bank(150); print('bank', round(time.time() - t0, 1), C.summ(b.d[('third', 0)]))
for m in H.MIXES:
    for kw in ({}, dict(lever_a=True, lever_b=True)):
        r = H.run_variant(b, m, quota=False, **kw); print(m, kw, r['final'], r['first'], r['raids'], r['raids_by'], r['deaths'], r['jacks'])
