import sys, statistics as stt
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M7')
import m2_core as M
for t in ('sv3B', 'asv3B', 'asv3B_b1', 'asv3B_b2', 'gb1t1', 'agb1t1', 'gb2t1', 'agb2t1', 'v2t2', 'av2t2', 'm1', 'a1'):
    print(t, {n: (len(M.ALL.get((t, 'greedy', n), {})), round(stt.mean(M.ALL[(t, 'greedy', n)].values()), 2)) for n in ('N', 'N-', 'E', 'R') if (t, 'greedy', n) in M.ALL})
