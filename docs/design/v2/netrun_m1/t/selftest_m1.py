"""M1 selftest for the tier / build-hook sim (run once per env config): python selftest_m1.py
(1) seeded replays: 4 greedy fights per node (N, N-, E, K, R) played twice are identical (HP lost, turns, cards);
(2) hooks are live when set: E_FW chips fire (fw_shots > 0) and FREE SOAK is used (free_soak > 0) over those fights; hooks off => both counters are 0;
(3) the planner's previewed HP lost == the replayed real result (hidechk) on every fight; (4) the tier knobs are the ones E_TIER names."""
import sys, os
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M1/t')
import sim, fast
bad = []; n = 0; fw = 0; fs = 0
for node in ('N', 'N-', 'E', 'K', 'R'):
    for seed in range(1, 5):
        del fast.HIDECHK[:]
        a = fast.play_fight(('E', seed, 'greedy', 0, 999, node)); hc = all(fast.HIDECHK)
        del fast.HIDECHK[:]
        b = fast.play_fight(('E', seed, 'greedy', 0, 999, node))
        n += 1
        if (a['lost'], a['nturns'], [t['cards'] for t in a['turns']]) != (b['lost'], b['nturns'], [t['cards'] for t in b['turns']]): bad.append(('replay', node, seed))
        if not hc: bad.append(('hidechk', node, seed))
        fw += a['use'].get('fw_shots', 0); fs += a['use'].get('free_soak', 0)
if sim.FW_CHIPS and fw == 0: bad.append('chips never fired')
if not sim.FW_CHIPS and fw: bad.append('chip counter without chips')
if sim.FREESOAK and fs == 0: bad.append('free soak never used')
if not sim.FREESOAK and fs: bad.append('free soak without the Daemon')
t = sim.TIER
if t >= 2 and sim.NODE_N[4] != 6: bad.append(('tier climax width', sim.NODE_N))
print(f"M1 selftest tier {t} chips {sim.FW_CHIPS} freesoak {sim.FREESOAK}: {n} fights replayed identically; fw_shots {fw}, free_soak {fs}; NODE_N {sim.NODE_N}; problems: {bad or 'none'}")
print('PASS' if not bad else 'FAIL')
