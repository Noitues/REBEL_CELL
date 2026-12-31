import sys, random
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_B1')
import sim
for seed in range(1, 30):
    st = sim.new(seed, None, 'N'); rng = random.Random(seed)
    for _ in range(sim.TURN_CAP):
        sim.start_turn(st, rng)
        o = sim.end_options(st)[-1]
        pre = sim.clone(st); fs0 = st['fsoak']; sim.end_turn(st, o)
        soaked = [e for e in st['elog'] if e[0] == 'hit' and e[15] > 0]
        if soaked and fs0:
            p2 = sim.clone(pre); p2['fsoak'] = 0; sim.end_turn(p2, o)
            print(seed, o, fs0, st['fsoak'], p2['fsoak'], [w['hp'] for w in st['wheel']], [w['hp'] for w in p2['wheel']], soaked[0], p2['use']['free_soak'], pre['use']['free_soak'], st['use']['free_soak'])
            sys.exit()
        st['hp'] = 999
        if sim.status(st): break
