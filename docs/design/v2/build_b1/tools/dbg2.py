import sys, random
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_B1')
import sim
for seed in range(1, 31):
    st = sim.new(seed, None, 'N'); rng = random.Random(seed); rr = random.Random(seed + 77)
    for _ in range(sim.TURN_CAP):
        sim.start_turn(st, rng)
        for _ in range(rr.randrange(0, 4)):
            acts = sim.actions(st)
            if not acts: break
            sim.apply(st, rr.choice(acts))
        for o in sim.end_options(st):
            s2 = sim.clone(st); pv = sim.preview(s2, o); sim.end_turn(s2, o)
        fs0 = st.get('fsoak', 0); o = sim.end_options(st)[-1]
        pre = sim.clone(st); sim.end_turn(st, o); st['hp'] = 999
        soaked = [e for e in st['elog'] if e[0] == 'hit' and e[15] > 0]
        if len(soaked) == 1 and fs0 > 0:
            p2 = sim.clone(pre); p2['fsoak'] = 0; sim.end_turn(p2, o)
            d = [a_['hp'] - b_['hp'] for a_, b_ in zip(st['wheel'], p2['wheel'])]
            if sum(d) != soaked[0][15]:
                print(seed, st['turn'], o, fs0, pre['fsoak'], st['fsoak'], [w['hp'] for w in pre['wheel']], [w['hp'] for w in st['wheel']], [w['hp'] for w in p2['wheel']], soaked[0], [e for e in p2['elog'] if e[0]=='hit']); sys.exit()
        if sim.status(st): break
