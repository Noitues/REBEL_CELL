"""E12b selftest: run with E_E12=trig2,set E_T2EX=E,K,R.
(1) the Rack exemption: Trigger may target ring +1 units at E / K / R, never at N (and ring +2 everywhere); (2) every pool fight's chosen line replayed on the real
state (hidden-sector planners) gave the planner's previewed HP lost / dealt / kills (hidechk); (3) seeded replays: fights played twice are identical;
(4) 'K' with the exemption == 'E' with the exemption seed for seed (the layer-4 Rack plays the Elite lineup)."""
import sys, os, json, glob, random, collections
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_E12b')
import sim
assert 'trig2' in sim.E12 and sim.T2EX == {'E', 'K', 'R'}, (sim.E12, sim.T2EX)
bad = []; n1 = collections.Counter(); n2 = collections.Counter()
for node in ('N', 'E', 'K', 'R'):
    for seed in range(1, 41):
        st = sim.new(seed, 999, node); rng = random.Random(seed)
        for t in range(6):
            sim.start_turn(st, rng)
            if sim.status(st): break
            st['hand'] = sorted(set(st['hand']) | {'Trigger'}); st['ram'] = max(st['ram'], 1)
            for a in sim.actions(st):
                if a[0] == 'Trigger':
                    d = sim.find_unit(st, a[1])[0]
                    if d == 1: n1[node] += 1
                    if d == 2: n2[node] += 1
            sim.end_turn(st, None)
            if sim.status(st): break
if n1['N']: bad.append('ring +1 Trigger at a Router')
for nd in ('E', 'K', 'R'):
    if not n1[nd]: bad.append(f'no ring +1 Trigger at {nd}')
P = {}; dup = 0; dupbad = 0; hid = 0; hidbad = 0
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_E12b/pools/*.jsonl'):
    for l in open(fn):
        x = json.loads(l); k = (x['tag'], x['policy'], x['node'], x['seed']); v = (x['lost'], x['nturns'], x['cards'])
        if x['policy'] != 'novice': hid += 1; hidbad += not x['hidechk']
        if k in P: dup += 1; dupbad += P[k] != v
        P[k] = v
if hidbad: bad.append(f'hidechk {hidbad}')
if dupbad: bad.append(f'replay mismatch {dupbad}')
kk = [s for (t, p, nd, s) in P if t == 'ch_ex' and p == 'greedy' and nd == 'K']
kbad = sum(P[('ch_ex', 'greedy', 'K', s)] != P[('ch_exall', 'greedy', 'E', s)] for s in kk if ('ch_exall', 'greedy', 'E', s) in P)
if kbad: bad.append(f'K != E {kbad}')
print(f'selftest E12b: ring +1 Trigger targets N {n1["N"]} E {n1["E"]} K {n1["K"]} R {n1["R"]} (ring +2: {dict(n2)}); planner line replayed on the real state '
      f'== preview {hid - hidbad}/{hid} fights; seeded replays {dup - dupbad}/{dup} identical; K == E {len(kk) - kbad}/{len(kk)}; problems: {bad or "none"}')
print('PASS' if not bad else 'FAIL')
