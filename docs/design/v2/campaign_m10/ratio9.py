import sys, os, statistics as stt
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import m2_core as M
A = M.ALL
for tg, tl in (('a1', 'a1'), ('m1', 'fx'), ('v2t2', 'lv2t2'), ('sv3B', 'lv3t3'), ('gb1t1', 'lb1t1')):
    for nd in ('N', 'N-', 'E', 'R'):
        g = A.get((tg, 'greedy', nd), {}); l = A.get((tl, 'look', nd), {})
        s = sorted(set(g) & set(l))
        if not s: print(tg, tl, nd, 'no pairs', len(g), len(l)); continue
        mg = stt.mean(g[x] for x in s); ml = stt.mean(l[x] for x in s)
        print(tg, tl, nd, 'n', len(s), 'greedy %.2f look %.2f ratio %.3f' % (mg, ml, ml / mg if mg else 0), 'all greedy %.2f' % stt.mean(g.values()))
