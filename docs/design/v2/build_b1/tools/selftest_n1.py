"""N1 selftest: python tools/selftest_n1.py
1. no-Adjuster fights: preview == resolve on every END TURN option (random card play, 40 seeds x N- / E- / R-); never won by an Adjuster kill;
   no Adjuster strike HP; the lineup equals the Adjuster fight's lineup of the same seed.
2. seeded replay: the same fight seed and policy give the same result twice (greedy, 3 seeds per node).
3. E_TIER / E_HEATCLX defaults leave E11 unchanged (node tuples).
4. map generator invariants over 3000 maps x 4 tiers (layer sizes, final Rack alone, layer 1 Routers, Racks at 4 and 7, 1-2 edges,
   no crossings, every node reachable both ways, one REST, Mainframe in 3-5, about one Elite per layer 3-6)."""
import sys, random
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1')
import sim, fast, netrun2 as nr
ok = True; msgs = []; npv = 0
for node in ('N-', 'E-', 'R-'):
    for seed in range(1, 41):
        st = sim.new(seed, None, node); rng = random.Random(seed); rr = random.Random(seed + 99)
        if st['lineup'] != sim.new(seed, None, node[0])['lineup']: ok = False; msgs.append(f'lineup {node} {seed}')
        for _ in range(sim.TURN_CAP):
            sim.start_turn(st, rng)
            if sim.arrival_raw(st) != sum(sim.hit_value(st, u) * u['w'] for u in st['rings'][0]['units']) and 0 not in st['stall']:
                ok = False; msgs.append('adjuster strike in a no-Adjuster fight')
            for _ in range(rr.randrange(0, 4)):
                acts = sim.actions(st)
                if not acts: break
                sim.apply(st, rr.choice(acts))
            for o in sim.end_options(st):
                s2 = sim.clone(st); pv = sim.preview(s2, o); pre = sim.clone(s2); sim.end_turn(s2, o)
                if (pv['dealt'], pv['taken'], pv['hp'], pv['log']) != (s2['dealt'], s2['taken'], s2['hp'], s2['elog']) or not sim.log_accounts(pre, s2, s2['elog']):
                    ok = False; msgs.append(f'preview {node} {seed}')
                npv += 1
            sim.end_turn(st, None); st['hp'] = 999
            s_ = sim.status(st)
            if s_ == 'win' and not sim.lineup_spent(st): ok = False; msgs.append(f'win without the lineup spent {node} {seed}')
            if s_: break
        if not sim.lineup_spent(st): ok = False; msgs.append(f'fight did not run to the lineup end {node} {seed}')
nrep = 0
for node in ('N', 'N-', 'E', 'R-'):
    for seed in (3, 7, 11):
        a = fast.play_fight(('E', seed, 'greedy', 0, 999, node)); b = fast.play_fight(('E', seed, 'greedy', 0, 999, node)); nrep += 1
        if (a['lost'], a['nturns'], a['hp'], a['turns']) != (b['lost'], b['nturns'], b['hp'], b['turns']): ok = False; msgs.append(f'replay {node} {seed}')
if (sim.NODE_N, sim.ELITE, sim.RACK) != ((0, 0, 10, 2, 4, 0.0), (0, 0, 10, 3, 6, 0.3), (1, 0, 10, 3, 6, 0.3)) and sim.TIER == 1 and not sim.HEAT_CLX:
    ok = False; msgs.append('defaults moved')
nmaps = 0
for tier in (1, 2, 3, 4):
    for s in range(1, 3001):
        L = nr.gen_map(s, tier); nmaps += 1
        if len(L) != 7 or len(L[6]) != 1 or L[6][0]['kind'] != 'F': ok = False; msgs.append(f'final {s}')
        if any(not 2 <= len(l) <= 4 for l in L[:6]): ok = False; msgs.append(f'size {s}')
        if any(x['kind'] != 'R' for x in L[0]): ok = False; msgs.append(f'layer1 {s}')
        if sum(1 for x in L[3] if x['kind'] == 'K') != 1 or sum(1 for l in L for x in l if x['kind'] == 'K') != 1: ok = False; msgs.append(f'rack4 {s}')
        if sum(1 for l in L for x in l if x['kind'] == 'H') < 1: ok = False; msgs.append(f'rest {s}')
        if sum(1 for l in L[2:5] for x in l if x['kind'] == 'M') != 1: ok = False; msgs.append(f'mainframe {s}')
        for ln in range(2, 6):
            if not 1 <= sum(1 for x in L[ln] if x['kind'] == 'E') + sum(1 for x in L[ln] if x['kind'] == 'K') <= 3: ok = False; msgs.append(f'elites {s}')
        for li in range(6):
            last = -1
            for x in L[li]:
                if not 1 <= len(x['next']) <= 2: ok = False; msgs.append(f'edges {s}')
                t = sorted(i for (_, i) in x['next'])
                if t[0] < last: ok = False; msgs.append(f'cross {s}')
                last = t[-1]
            if {i for x in L[li] for (_, i) in x['next']} != set(range(len(L[li + 1]))): ok = False; msgs.append(f'cover {s}')
print(f'selftest N1: no-Adjuster preview==resolve {npv} END TURN options (120 fights); seeded replays {nrep}; maps {nmaps}; problems: {msgs[:5] if msgs else "none"}')
print('PASS' if ok else 'FAIL')
