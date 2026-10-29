P = 'D:/rc_tmp/combat_concepts/D4_E12/tuning/fast.py'
s = open(P, encoding='utf-8').read()
def rep(a, b):
    global s
    assert s.count(a) == 1, a[:60]
    s = s.replace(a, b)
rep('''def choose_strong(game, st, turn_seed):
    outs, _ = enumerate_outcomes(game, st)
    cand = census.candidates(outs, RO_K)
    best = None
    for o in cand:
        s = pickle.loads(o['blob'])
        v = (0.01 if sim.SCORE_MODE == 'hp' else 0.1) * o['score'] + sum(rollout_value(game, s, 1000 * turn_seed + j) for j in range(RO_N)) / RO_N
        if best is None or v > best[0] + 1e-9: best = (v, o)
    return best[1]''', '''SETSTAT = []


def with_set(best, val):
    """E12 'set', second stage: the best line (value v, outcome o) is re-valued with each other step for next turn; returns the outcome to play
    (a copy with the chosen state blob when another step wins by more than SET_EPS)"""
    v, o = best
    s = pickle.loads(o['blob']); xs = sim.set_choices_after(s)
    if not xs: return o
    bx = None
    for x, s2 in sim.set_variants(s, xs):
        w = val(o, s2)
        if w > v + SET_EPS: v = w; bx = (x, s2)
    SETSTAT.append(bx is not None)
    if bx is None: return o
    o2 = dict(o); o2['blob'] = pickle.dumps(bx[1], -1); o2['plan'] = o['plan'][:-1] + (('end', ('set', o['plan'][-1][1], bx[0])),)
    return o2


SET_EPS = float(os.environ.get('E_SETEPS', 0.5))


def choose_strong(game, st, turn_seed):
    outs, _ = enumerate_outcomes(game, st)
    cand = census.candidates(outs, RO_K)
    best = None
    def val(o, s):
        return (0.01 if sim.SCORE_MODE == 'hp' else 0.1) * o['score'] + sum(rollout_value(game, s, 1000 * turn_seed + j) for j in range(RO_N)) / RO_N
    for o in cand:
        v = val(o, pickle.loads(o['blob']))
        if best is None or v > best[0] + 1e-9: best = (v, o)
    return with_set(best, val)''')
rep('''    outs, _ = enumerate_outcomes(game, st)
    cand = census.candidates(outs, L3_K)
    best = None
    for o in cand:
        s = pickle.loads(o['blob']); v = o['score']
        if game.status(s) is None:''', '''    outs, _ = enumerate_outcomes(game, st)
    cand = census.candidates(outs, L3_K)
    best = None
    for o in cand:
        v = _l3_val(game, o, pickle.loads(o['blob']), seed)
        if best is None or v > best[0] + 1e-9: best = (v, o)
    return with_set(best, lambda o, s: _l3_val(game, o, s, seed))


def _l3_val(game, o, s, seed):
    if True:
        v = o['score']
        if game.status(s) is None:''')
rep('''        elif game.status(s) == 'lose': v -= (10 * sim.HPW if sim.SCORE_MODE == 'hp' else 200)
        if best is None or v > best[0] + 1e-9: best = (v, o)
    return best[1]''', '''        elif game.status(s) == 'lose': v -= (10 * sim.HPW if sim.SCORE_MODE == 'hp' else 200)
        return v''')
rep("""            r['soak'] = o['plan'][-1][1] is not None""", """            r['soak'] = sim.split_opt(o['plan'][-1][1])[0] is not None; r['set'] = sim.split_opt(o['plan'][-1][1])[1]""")
open(P, 'w', encoding='utf-8').write(s); print('ok')
