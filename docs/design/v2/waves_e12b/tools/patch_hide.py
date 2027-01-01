"""E12b patch: planners no longer see a wave's sectors before the player does (E_HIDE=1, default). At each root decision the planner
plays on a copy whose not-yet-entered waves get rerolled sectors (same kinds / widths, a seeded guess); the chosen plan is then
replayed on the real state (cards and END TURN option), so the real lineup is never read by the choice."""
p = 'D:/rc_tmp/combat_concepts/D4_E12b/fast.py'
s = open(p, encoding='utf-8').read()
def rep(a, b, n=1):
    global s
    assert s.count(a) == n, (a, s.count(a)); s = s.replace(a, b)
rep("""            if policy == 'greedy':
                r, outs = census.analyze_turn(game, st, seed <= two); o = outs[0]
            elif policy == 'strong':
                o = choose_strong(game, st, seed * 100 + st['turn']); r = {}
            elif policy == 'look3':
                o = choose_look3(game, st, seed * 100 + st['turn']); r = {}
            else:
                o = choose_fv(game, st, policy); r = {}
            st = pickle.loads(o['blob'])""",
"""            real = st
            if HIDE: st = hidden_view(st, random.Random(seed * 7717 + 31 * st['turn'] + 5))
            if policy == 'greedy':
                r, outs = census.analyze_turn(game, st, seed <= two); o = outs[0]
            elif policy == 'strong':
                o = choose_strong(game, st, seed * 100 + st['turn']); r = {}
            elif policy == 'look3':
                o = choose_look3(game, st, seed * 100 + st['turn']); r = {}
            else:
                o = choose_fv(game, st, policy); r = {}
            if HIDE:
                st = real
                for a in o['plan'][:-1]: game.apply(st, a)
                game.end_turn(st, o['plan'][-1][1])
                HIDECHK.append((st['taken'], st['dealt'], st['kills']) == (o['taken'], o['dealt'], o['kills']))
            else:
                st = pickle.loads(o['blob'])""")
rep("""def play_fight(args):""", """HIDE = os.environ.get('E_HIDE', '1') == '1'
HIDECHK = []


def hidden_view(st, r):
    \"\"\"a copy of st whose waves not yet on the board (index >= nfut) carry guessed sectors: same kinds and widths, placed as gen_lineup places them\"\"\"
    s = census.clone(st); lu = [list(w) for w in s['lineup']]
    for i in range(s['nfut'], len(lu)):
        specs = [(k, w) for k, w, _ in lu[i]]
        for _try in range(200):
            free = [True] * sim.SECT; out = []; ok = True
            for k, w in specs:
                opts = [x for x in range(sim.SECT) if all(free[(x + j) % sim.SECT] for j in range(w))]
                if not opts: ok = False; break
                x = r.choice(opts)
                for j in range(w): free[(x + j) % sim.SECT] = False
                out.append((k, w, x))
            if ok: break
        lu[i] = out
    s['lineup'] = lu
    return s


def play_fight(args):""")
open(p, 'w', encoding='utf-8').write(s); print('ok')
