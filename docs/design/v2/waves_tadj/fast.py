"""E10 fast census (HP-first score in every policy; real choice reported on the E9 and the E10 definitions): python tuning/fast.py TAG NGREEDY NLOOK [NRANDOM] [NSTRONG]
(env E_* picks the variant; E_CHASE=scrap|card|daemon|heat weights one star challenge); appends one JSON line to tuning/results.jsonl.
Policies: greedy (this turn's best line), look (lookahead-2, census.choose), random (random legal cards), novice (random card with a positive immediate effect),
strong (best-of-N greedy rollouts to fight end), look3 (lookahead over 2 future turns)."""
import sys, os, json, time, random, pickle
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M7/t')
import sim, census
from multiprocessing import Pool
FV = []
OUT = 'D:/rc_tmp/combat_concepts/D4_M7/t/results_fast.jsonl'
CAP = int(os.environ.get('E_PLANCAP', 5000))


def nbr(s): return sum(1 for sl in s['wheel'] if sl['hp'] <= 0)


def enumerate_outcomes(game, st, cap=CAP):
    """census.enumerate_outcomes plus the chase term in the score (0 unless E_CHASE is set); duplicate end states merge on sim.key"""
    seen = set(); outs = {}; capped = False
    pool0 = game.pool(st); c0 = game.chase(st); b0 = nbr(st)
    stack = [(st, ())]
    while stack:
        s, plan = stack.pop()
        k = game.key(s)
        if k in seen: continue
        seen.add(k)
        for e in sim._soak_options(s):          # E12: planners enumerate soak options; the set step is chosen at the root (choose_look3 / choose_strong)
            s2 = census.clone(s); game.end_turn(s2, e)
            ek = (game.key(s2), s2['dealt'], s2['taken'], s2['kills'])
            if ek not in outs:
                if len(outs) >= cap: capped = True; continue
                o = dict(dealt=s2['dealt'], taken=s2['taken'], kills=s2['kills'], slost=pool0 - game.pool(s2),
                         setup=game.setup(s2), plan=plan + (('end', e),), blob=pickle.dumps(s2, -1), brk=nbr(s2) - b0)
                o['score'] = census.score(o) + game.chase(s2) - c0
                o['score_old'] = sim.score_old(o)
                outs[ek] = o
        if game.status(s) is not None: continue
        for a in game.actions(s):
            s3 = census.clone(s); game.apply(s3, a)
            stack.append((s3, plan + (a,)))
    lst = sorted(outs.values(), key=lambda o: (-o['score'], -o['setup'], repr(o['plan'])))
    return lst, capped


census.enumerate_outcomes = enumerate_outcomes


def choose_fv(game, st, policy, k=None):
    k = k or census.LOOK_K
    outs, _ = enumerate_outcomes(game, st)
    if policy == 'greedy': return outs[0]
    cand = census.candidates(outs, k)
    seeds = [11, 12, 13, 14][:int(os.environ.get('LOOK_DRAWS', 2))]
    best = None
    for o in cand:
        v = o['score'] + census.next_best(game, o, seeds)
        if best is None or v > best[0] + 1e-9: best = (v, o)
    c = best[1]; g0 = outs[0]
    cards = lambda o: sorted(a[0] for a in o['plan'] if a[0] != 'end')
    FV.append((int((c['dealt'], c['taken'], c['kills'], c['slost']) != (g0['dealt'], g0['taken'], g0['kills'], g0['slost'])), int(cards(c) != cards(g0)), len(outs) > 1))
    return c


census.choose = choose_fv
RC_BAND = int(os.environ.get('E_RCBAND', 1))


def pareto_e10(outs):
    """outcome-distinct lines on (HP lost, slice pips lost, damage + 25 per kill), Pareto front (fewer HP, fewer pips, more damage)"""
    pts = {}
    for o in outs:
        p = (-o['taken'], -o['slost'], o['dealt'] + 25 * o['kills'])
        if p not in pts: pts[p] = o
    keys = list(pts)
    return [pts[p] for p in keys if not any(q != p and all(q[i] >= p[i] for i in range(3)) for q in keys)]


def analyze_turn(game, st, with_two_turn, k=8, draws=4):
    """E10: real choice on both definitions.
    E9 (old): 2+ Pareto lines on (damage + 25 x kills, -HP, setup) within 25 % of the best E9 score (the E9 score, so the number is comparable).
    E10 (new): 2+ outcome-distinct Pareto lines on (-HP, -slice pips, damage + 25 x kills) within RC_BAND HP of the least-HP line (band 1; band 0 reported too)."""
    outs, capped = enumerate_outcomes(game, st)
    r = dict(nplans=len(outs), capped=capped)
    bo = max(o['score_old'] for o in outs); thr = bo - 0.25 * abs(bo)
    r['real'] = sum(1 for o in census.pareto(outs) if o['score_old'] >= thr) >= 2
    best_t = min(o['taken'] for o in outs); fr = pareto_e10(outs)
    r['real_new'] = sum(1 for o in fr if o['taken'] <= best_t + RC_BAND) >= 2
    r['real_new0'] = sum(1 for o in fr if o['taken'] <= best_t) >= 2
    r['zero_lines'] = sum(1 for o in outs if o['taken'] == 0)
    r['best_rank_old'] = sorted(outs, key=lambda o: -o['score_old']).index(outs[0]) + 1      # where the HP-first best ranks on the E9 score
    return r, outs


census.analyze_turn = analyze_turn
RO_K = int(os.environ.get('E_ROK', 6)); RO_N = int(os.environ.get('E_RON', 3)); RO_WIN = 60.0; RO_LOSE = -150.0


def rollout_value(game, s, seed):
    """play greedy to the fight end from resolved state s; value = a win / loss term + 8 per HP left - 2 per broken slice"""
    s = census.clone(s); rng = random.Random(seed); tot = 0.0
    while game.status(s) is None and s['turn'] <= game.TURN_CAP:
        game.start_turn(s, rng)
        o = enumerate_outcomes(game, s, cap=1500)[0][0]; tot += o['score']; s = pickle.loads(o['blob'])
    stt = game.status(s)
    v = (RO_WIN if stt == 'win' else RO_LOSE) + 8.0 * max(0, s['hp']) - 2.0 * sum(1 for sl in s['wheel'] if sl['hp'] <= 0)
    return v * sim.HPW / 8.0 if sim.SCORE_MODE == 'hp' else v         # E10: in HP units (a win = 7.5 HP, a loss = -18.75 HP, a broken slice = 0.25 HP)


SETSTAT = []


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
    return with_set(best, val)


def random_turn(game, st, rr):
    """random legal cards: keep playing a random legal card (stop with 25 % per step), then END TURN"""
    plan = []
    while True:
        acts = game.actions(st)
        if not acts or rr.random() < 0.25: break
        a = rr.choice(acts); game.apply(st, a); plan.append(a)
    game.end_turn(st, rr.choice(sim._soak_options(st)))
    return plan


def _now_score(game, st, pool0, opt=None):
    s2 = census.clone(st); game.end_turn(s2, opt)
    return census.score(dict(dealt=s2['dealt'], taken=s2['taken'], kills=s2['kills'], slost=pool0 - game.pool(s2), brk=nbr(s2) - nbr(st)))


def novice_turn(game, st, rr, pool0):
    """sensible novice: play a random card among those whose immediate effect (this END TURN, no further cards) beats not playing it; no planning.
    Soak: a random END TURN option."""
    plan = []
    while True:
        acts = game.actions(st)
        if not acts: break
        base = _now_score(game, st, pool0)
        good = []
        for a in acts:
            s3 = census.clone(st); game.apply(s3, a)
            if _now_score(game, s3, pool0) > base + 1e-9: good.append(a)
        if not good: break
        a = rr.choice(good); game.apply(st, a); plan.append(a)
    game.end_turn(st, rr.choice(sim._soak_options(st)))
    return plan


L3_K = int(os.environ.get('E_L3K', 6)); L3_K2 = int(os.environ.get('E_L3K2', 3)); L3_D = int(os.environ.get('E_L3D', 2))


def choose_look3(game, st, seed):
    """lookahead over two future turns: top lines now; for each, L3_D draws of next turn, its top L3_K2 lines, each valued by the best turn after (1 draw)"""
    outs, _ = enumerate_outcomes(game, st)
    cand = census.candidates(outs, L3_K)
    best = None
    for o in cand:
        v = _l3_val(game, o, pickle.loads(o['blob']), seed)
        if best is None or v > best[0] + 1e-9: best = (v, o)
    return with_set(best, lambda o, s: _l3_val(game, o, s, seed))


def _l3_val(game, o, s, seed):
    if True:
        v = o['score']
        if game.status(s) is None:
            tot = 0.0
            for j in range(L3_D):
                s2 = census.clone(s); game.start_turn(s2, random.Random(seed * 1000 + 17 * j + 1))
                o2s, _ = enumerate_outcomes(game, s2, cap=2000)
                b2 = None
                for o2 in census.candidates(o2s, L3_K2)[:2 * L3_K2]:
                    w = o2['score'] + census.next_best(game, o2, [seed * 1000 + 17 * j + 9])
                    if b2 is None or w > b2: b2 = w
                tot += b2
            v += tot / L3_D
        elif game.status(s) == 'lose': v -= (10 * sim.HPW if sim.SCORE_MODE == 'hp' else 200)
        return v


HIDE = os.environ.get('E_HIDE', '1') == '1'
HIDECHK = []


def hidden_view(st, r):
    """a copy of st whose waves not yet on the board (index >= nfut) carry guessed sectors: same kinds and widths, placed as gen_lineup places them"""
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


def play_fight(args):
    gname, seed, policy, two = args[:4]; hp_in = args[4] if len(args) > 4 else None; node = args[5] if len(args) > 5 else 'N'
    game = census.GAMES[gname]
    del FV[:]
    st = game.new(seed, hp_in, node); rng = random.Random(seed); turns = []; pips = []; rr = random.Random(seed * 31 + 7)
    t2min = None
    while True:
        game.start_turn(st, rng)
        pips.append(sim.board_pips(st))
        if st['turn'] == 2 and game.status(st) is None: t2min = min(o['taken'] for o in enumerate_outcomes(game, census.clone(st))[0])
        if policy in ('random', 'novice'):
            plan = random_turn(game, st, rr) if policy == 'random' else novice_turn(game, st, rr, game.pool(st))
            r = dict(taken=st['taken'], raw=st['raw'], cards=[a[0] for a in plan])
        else:
            real = st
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
                st = pickle.loads(o['blob'])
            r['taken'] = o['taken']; r['raw'] = st['raw']; r['cards'] = [a[0] for a in o['plan'] if a[0] != 'end']
            r['soak'] = sim.split_opt(o['plan'][-1][1])[0] is not None; r['set'] = sim.split_opt(o['plan'][-1][1])[1]
        turns.append(r)
        if game.status(st) or st['turn'] > game.TURN_CAP: break
    s_ = game.status(st); win = s_ == 'win'
    ch = {c: sim.challenge_state(st, c, True) == 'met' for c in sim.CHALLENGE_ORDER}
    return dict(seed=seed, win=win, turns=turns, hp=st['hp'], nturns=len(turns), adjkill=not sim.adj_alive(st), adjdmg=st['adj']['mx'] - max(0, st['adj']['hp']), adjmx=st['adj']['mx'],
                lose_kind=('win' if win else ('hp' if st['hp'] <= 0 else 'cap')), hp0=st['hp0'], node=node, lost=sum(t['taken'] for t in turns), interf=st['interf'],
                broken=sum(1 for sl in st['wheel'] if sl['hp'] <= 0), ch=ch, stars=sim.stars(st), chosen=st['challenges'], fv=list(FV),
                use=dict(st['use']), pips=pips, ring=any(k == 'Ring' for k, w, s in st['lineup'][-1]), t2min=t2min,
                t2taken=(turns[1]['taken'] if len(turns) > 1 else None))


def fs(F):
    if not F: return {}
    nw = max(1, sum(f['win'] for f in F))
    U = {k: sum(f['use'][k] for f in F) for k in F[0]['use']}
    rf = [f for f in F if f['ring']]
    return dict(n=len(F), win=round(100 * sum(f['win'] for f in F) / len(F)), turns=round(sum(f['nturns'] for f in F) / len(F), 2),
                wturns=round(sum(f['nturns'] for f in F if f['win']) / nw, 2), adjkill=round(100 * sum(f['adjkill'] for f in F) / len(F)),
                hplost=round(sum(f['hp0'] - max(0, f['hp']) for f in F) / len(F), 1), cap=round(100 * sum(f['lose_kind'] == 'cap' for f in F) / len(F)),
                taken_pct=round(100 * sum(t['taken'] for f in F for t in f['turns']) / sum(f['nturns'] for f in F) / sim.MAXHP, 1),
                zero=round(100 * sum(1 for f in F for t in f['turns'] if t.get('raw', 0) > 0 and t['taken'] == 0) / max(1, sum(1 for f in F for t in f['turns'] if t.get('raw', 0) > 0))),
                soak_turns=round(100 * sum(1 for f in F for t in f['turns'] if t.get('soak')) / sum(f['nturns'] for f in F)),
                stars=round(sum(f['stars'] for f in F) / len(F), 2),
                ch={c: round(100 * sum(f['ch'][c] for f in F) / len(F)) for c in sim.CHALLENGE_ORDER},
                ch_drawn={c: round(100 * sum(f['ch'][c] for f in F if c in f['chosen']) / max(1, sum(1 for f in F if c in f['chosen']))) for c in sim.CHALLENGE_ORDER},
                interf=round(sum(f['interf'] for f in F) / len(F), 2), lost=round(sum(f['lost'] for f in F) / len(F), 2), lost_pct=round(100 * sum(f['lost'] for f in F) / len(F) / sim.MAXHP, 1), broken=round(sum(f['broken'] for f in F) / len(F), 2),
                use={k: round(v / len(F), 2) for k, v in U.items()},
                trig_twist_share=round(U['trig_twist'] / max(1, U['trig_hit']), 3),
                ring_fights=len(rf), ring_win=round(100 * sum(f['win'] for f in rf) / max(1, len(rf))),
                pip_unit_max=max(p[0] for f in F for p in f['pips']), pip_total_mean=round(sum(p[1] for f in F for p in f['pips']) / sum(len(f['pips']) for f in F), 1),
                pip_total_max=max(p[1] for f in F for p in f['pips']),
                t2zero=round(100 * sum(1 for f in F if f['t2taken'] == 0) / max(1, sum(1 for f in F if f['t2taken'] is not None))),
                t2can=round(100 * sum(1 for f in F if f['t2min'] == 0) / max(1, sum(1 for f in F if f['t2min'] is not None))),
                t2mean=round(sum(f['t2taken'] for f in F if f['t2taken'] is not None) / max(1, sum(1 for f in F if f['t2taken'] is not None)), 2))


def cw(T): return {c: round(sum(1 for t in T if c in t['cards']) / max(1, len(T)), 3) for c in sorted(set(sim.DECK))}


def summarize(g, l, rnd, strong, nov=(), l3=()):
    ts = [t for f in g for t in f['turns']]; n = len(ts)
    tl = [t for f in l for t in f['turns']]
    fv = [x for f in l for x in f['fv']]
    out = dict(greedy=fs(g), look=fs(l), greedy_same=fs([f for f in g if f['seed'] <= len(l)]), random=fs(rnd), strong=fs(strong), novice=fs(nov), look3=fs(l3),
               real=round(sum(t['real'] for t in ts) / n, 3), real_new=round(sum(t['real_new'] for t in ts) / n, 3), real_new0=round(sum(t['real_new0'] for t in ts) / n, 3),
               best_rank_old=round(sum(t['best_rank_old'] for t in ts) / n, 2), zero_lines=round(sum(t['zero_lines'] for t in ts) / n, 1), capped=sum(1 for t in ts if t['capped']), plans=round(sum(t['nplans'] for t in ts) / n),
               plans_max=max(t['nplans'] for t in ts),
               cards_g=cw(ts), cards_l=cw(tl), cards_r=cw([t for f in rnd for t in f['turns']]), cards_s=cw([t for f in strong for t in f['turns']]), cards_n=cw([t for f in nov for t in f['turns']]), cards_3=cw([t for f in l3 for t in f['turns']]),
               fv_outcome=round(sum(x[0] for x in fv) / max(1, len(fv)), 3), fv_cards=round(sum(x[1] for x in fv) / max(1, len(fv)), 3), n_g=n, n_l=len(tl))
    return out


if __name__ == '__main__':
    tag = sys.argv[1]; ng = int(sys.argv[2]); nl = int(sys.argv[3])
    nr = int(sys.argv[4]) if len(sys.argv) > 4 else 0; ns = int(sys.argv[5]) if len(sys.argv) > 5 else 0
    nn = int(sys.argv[6]) if len(sys.argv) > 6 else 0; n3 = int(sys.argv[7]) if len(sys.argv) > 7 else 0
    procs = int(os.environ.get('E_PROCS', 6)); t0 = time.time()
    with Pool(procs) as p:
        g = p.map(play_fight, [('E', s, 'greedy', 0) for s in range(1, ng + 1)], chunksize=1)
        l = p.map(play_fight, [('E', s, 'look', 0) for s in range(1, nl + 1)], chunksize=1) if nl else []
        rnd = p.map(play_fight, [('E', s, 'random', 0) for s in range(1, nr + 1)], chunksize=1) if nr else []
        strong = p.map(play_fight, [('E', s, 'strong', 0) for s in range(1, ns + 1)], chunksize=1) if ns else []
        nov = p.map(play_fight, [('E', s, 'novice', 0) for s in range(1, nn + 1)], chunksize=1) if nn else []
        l3 = p.map(play_fight, [('E', s, 'look3', 0) for s in range(1, n3 + 1)], chunksize=1) if n3 else []
    out = summarize(g, l or g[:1], rnd, strong, nov, l3)
    out['tag'] = tag; out['secs'] = round(time.time() - t0)
    out['env'] = {k: v for k, v in os.environ.items() if k.startswith('E_')}
    open(OUT, 'a').write(json.dumps(out) + '\n')
    G, L = out['greedy'], out['look']
    R = out['random']; S = out['strong']; N = out['novice']; L3 = out['look3']
    print(f"{tag}: greedy {G['win']}% look {L['win']}% | turns {G['turns']}/{L['turns']} adjkill {G['adjkill']}/{L['adjkill']}% | taken g {G['taken_pct']} l {L['taken_pct']}"
          + (f" r {R['taken_pct']} (win {R['win']})" if R else '') + (f" s {S['taken_pct']} (win {S['win']}, zero {S['zero']})" if S else '') + (f" n {N['taken_pct']} (win {N['win']})" if N else '')
          + (f" l3 {L3['taken_pct']} (win {L3['win']}, zero {L3['zero']})" if L3 else '') + f" zero g/l {G['zero']}/{L['zero']} soakT {G['soak_turns']}/{L['soak_turns']}" +
          f"% | t2zero g/l {G['t2zero']}/{L['t2zero']} can {L['t2can']} | ref/f {G['use']['refunds']}/{L['use']['refunds']} | real {out['real']:.0%} new {out['real_new']:.0%} ({out['real_new0']:.0%}) fv {out['fv_outcome']:.0%} | Trig {out['cards_g']['Trigger']:.0%}/{out['cards_l']['Trigger']:.0%} Twist {out['cards_g'].get('Twist', 0):.0%}/{out['cards_l'].get('Twist', 0):.0%} "
          f"min g {min(out['cards_g'].items(), key=lambda x: x[1])} l {min(out['cards_l'].items(), key=lambda x: x[1])} Brace {out['cards_g'].get('Brace', 0):.0%}/{out['cards_l'].get('Brace', 0):.0%} | twl {G['trig_twist_share']:.0%} | ring win {G['ring_win']}% ({G['ring_fights']}) "
          f"| pips unit {G['pip_unit_max']} tot {G['pip_total_mean']}/{G['pip_total_max']} | capped {out['capped']}/{out['n_g']} plans {out['plans']} | {out['secs']}s", flush=True)
