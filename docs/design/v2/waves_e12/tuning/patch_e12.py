P = 'D:/rc_tmp/combat_concepts/D4_E12/sim.py'
s = open(P, encoding='utf-8').read()


def rep(a, b, n=1):
    global s
    assert s.count(a) == n, (a[:70], s.count(a))
    s = s.replace(a, b)


# knobs
rep("# ---- E11 ----\n", """# ---- E12 (make the third printed turn matter) ----
E12 = set(x for x in E('E_E12', 'set').split(',') if x and x != 'off')   # 'set' | 'retain' | 'twd' | 'tag' (comma list; 'off' = E11)
SET_STEPS = [int(x) for x in E('E_SETSTEPS', '0,1,2').split(',')]       # 'set': the values END TURN may give next turn's step
RETAIN = int(E('E_RETAIN', 5))                                           # 'retain': unplayed cards kept at END TURN (at most this many); the hand refills to HAND
# ---- E11 ----
""")
rep("dseed=seed, refl=[])", "dseed=seed, refl=[], twp=0, setx=None)")
# step(): twd = a Twist on ring +2 turns that wave one extra at the END of NEXT turn (when it moves ring +1 -> ring 0)
rep("""    if k == 0:
        x += st['twist']
        if d is not None and st['twr'][0] == d: x += st['twr'][1]
    return x""", """    if k == 0:
        x += st['twist']
        if d is not None and st['twr'][0] == d and 'twd' not in E12: x += st['twr'][1]
        if d == 1 and st.get('twp'): x += st['twp']            # E12 'twd': the Twist played last turn on ring +2 turns this ring now
    elif k == 1 and d == 1 and 'twd' in E12 and st['twr'][0] == 2: x += st['twr'][1]
    return x""")
rep("def arrival_sector(st, d, s): return (s + sum(step(st, i, d if i == 0 else None) for i in range(d))) % SECT",
    "def arrival_sector(st, d, s): return (s + sum(step(st, i, d - i) for i in range(d))) % SECT")
rep("""    for i in range(d):
        cur = (cur + step(st, i, d if i == 0 else None)) % SECT; pts.append((d - 1 - i, cur))""",
    """    for i in range(d):
        cur = (cur + step(st, i, d - i)) % SECT; pts.append((d - 1 - i, cur))""")
# start_turn: retain
rep("""    hand = []
    t = st['turn']
    for _ in range(HAND_EARLY[t - 1] if t <= len(HAND_EARLY) else HAND):""",
    """    hand = list(st['hand']) if 'retain' in E12 else []
    t = st['turn']
    for _ in range((HAND_EARLY[t - 1] if t <= len(HAND_EARLY) else HAND) - len(hand)):""")
rep("""                if st['twr'] == (0, 0): acts += [(c, (d, x)) for d in (1, 2) if st['rings'][d]['units'] for x in (1, -1)]""",
    """                if st['twr'] == (0, 0): acts += [(c, (d, x)) for d in ((2,) if 'twd' in E12 else (1, 2)) if st['rings'][d]['units'] for x in (1, -1)]""")
rep('''def end_options(st):
    """END TURN options = the soak choice: None (every pip past the block costs HP), 'all', or a tuple of slice indices that soak"""
    if SOAK == 'off': return [None]''', '''def printed_next(st):
    """the printed step for the end of next turn (next turn's step unless this END TURN sets it); a Hold this turn is counted"""
    return st['rsched'][st['turn'] - 1] if st.get('hold') else st['rsched'][st['turn']]


def set_choices(st):
    """E12 'set': the values this END TURN may give next turn's step instead of the printed one ([] = nothing to set)"""
    if 'set' not in E12 or st['done'] or status(st): return []
    if not any(r['units'] for r in st['rings'][1:]) and st['nfut'] >= len(st['lineup']): return []
    p = printed_next(st)
    return [x for x in SET_STEPS if x != p]


def end_options(st):
    """END TURN options = the soak choice, x (E12 'set') the step for next turn. A soak option is None, 'all' or a tuple of slice indices;
    a set option is ('set', soak option, step). The plain soak options keep the printed step."""
    base = _soak_options(st)
    xs = set_choices(st)
    return base + [('set', o, x) for o in base for x in xs]


def split_opt(opt):
    """END TURN option -> (soak option, set step or None)"""
    if isinstance(opt, tuple) and opt and opt[0] == 'set': return opt[1], opt[2]
    return opt, None


def set_variants(st_after, xs):
    """E12 fast path for the planners: from the state after END TURN with soak option o, the states END TURN with ('set', o, x) gives
    (only next turn's step differs; the selftest checks this equals end_turn)"""
    out = []
    for x in xs:
        s2 = clone(st_after); s2['rsched'] = list(s2['rsched']); s2['rsched'][s2['turn'] - 1] = x; s2['setx'] = x; out.append((x, s2))
    return out


def _soak_options(st):
    if SOAK == 'off': return [None]''')
rep("""def end_turn(st, opt):
    st['elog'] = []; st['soak'] = opt""", """def end_turn(st, opt):
    opt, setx = split_opt(opt)
    st['elog'] = []; st['soak'] = opt""")
rep("""    if st['hold']: t_ = st['turn'] - 1; st['rsched'] = st['rsched'][:t_] + [0] + st['rsched'][t_:]
    st['hold'] = 0""", """    if st['hold']: t_ = st['turn'] - 1; st['rsched'] = st['rsched'][:t_] + [0] + st['rsched'][t_:]
    st['hold'] = 0
    if setx is not None: st['rsched'] = list(st['rsched']); st['rsched'][st['turn']] = setx      # E12 'set': next turn's step (index = next turn - 1)
    st['setx'] = setx
    st['twp'] = st['twr'][1] if ('twd' in E12 and st['twr'][0] == 2) else 0                  # E12 'twd': the Twist on ring +2 turns ring +1 next turn""")
rep("""    st['discard'] += st['hand']; st['hand'] = []; st['bank'] = min(BANK, st['ram'])""",
    """    if 'retain' in E12:
        keep = st['hand'][:RETAIN]; st['discard'] += st['hand'][RETAIN:]; st['hand'] = keep
    else:
        st['discard'] += st['hand']; st['hand'] = []
    st['bank'] = min(BANK, st['ram'])""")
rep("""            for u in r['units']:
                if not u['h']:
                    if u['kind'] != 'Ring' or RING_GROW: u['g'] += GROW""", """            for u in r['units']:
                if u['h'] and 'tag' in E12: u['tag'] = 1
                if not u['h'] and not u.get('tag'):
                    if u['kind'] != 'Ring' or RING_GROW: u['g'] += GROW""")
rep("tuple(sorted((u['id'], u['hp'], u['sh'], u['g'], u['s']) for u in r['units']))", "tuple(sorted((u['id'], u['hp'], u['sh'], u['g'], u['s'], u.get('tag', 0)) for u in r['units']))")
rep("st['refn'], st['ndraw'])", "st['refn'], st['ndraw'], st.get('twp', 0))")
open(P, 'w', encoding='utf-8').write(s)
print('ok')
