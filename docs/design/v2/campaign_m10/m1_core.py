"""M1 core: E12b pools (adopted rule) + the N1b jack-out composer, with per-node visit records for the Heat model.
Rule: E_E12=trig2,set E_NODEN=0,0,10,2,3,0 E_T2EX=E,K,R (hidden-sector planners). Pools: pools/*.jsonl (E12b's + the M1 top-ups)."""
import sys, json, glob, random, statistics as stt
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M2')
import netrun2 as nr
from netrun2 import node_of, paths_from, FIGHT, REWARD, MAXHP, SAFETY
LAST = 6
CHIP_P = 0.0     # M5: probability an Elite (E) cleared in the run adds a +1 shot chip; each chip scales later fights' HP loss by CHIP_F
CHIP_F = 1.0
KCHIP_P = 0.0    # M6: probability the layer-4 Rack (K) capture also gives a +1 shot chip / Daemon-equivalent (same factor CHIP_F)
CHIPS0 = 0       # M7: +1 shot chips the operative starts the run with (Rank 2 / 3 Firmware sockets), each x CHIP_F
CAP = 99        # M8: capacity of the operative's chip slots (base build 2 + Rank sockets); an earned chip beyond it is lost
BOTH = False     # M10: an Elite / layer-4 Rack offer gives the typed defense card AND the chip
NCARD = 0        # M7: the first NCARD chip offers this run (Elite / layer-4 Rack wins) are taken as a typed defense card instead of the chip
RUNHP = MAXHP     # run HP (30; a veteran 30 + Rank): set by the caller
NAME = dict(look='Good (lookahead-2)', greedy='Okay (greedy)', novice='Bad (novice)')
SPEC = {   # sim node -> pool 'tag[:node]' per policy (the adopted rule at every node; K = the Elite lineup, seed-for-seed equal to E under the exemption)
    'look':   {'N': 'gap_ch', 'N-': 'fx', 'E': 'fx', 'K': 'fx:E', 'R': 'fx'},
    'greedy': {'N': 'm1', 'N-': 'm1', 'E': 'm1', 'K': 'm1:E', 'R': 'm1'},
    'novice': {'N': 'm1', 'N-': 'm1', 'E': 'm1', 'K': 'm1:E', 'R': 'm1'}}
P = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M2/pools/*.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        P.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']


def pools_for(pol, spec=None, P=P):
    out = {}
    for sn, t in (spec or SPEC[pol]).items():
        tag, _, nd = t.partition(':'); nd = nd or sn
        d = P.get((tag, pol, nd), {})
        out[sn] = [d[s] for s in sorted(d)]
        if not out[sn]: raise KeyError((tag, pol, nd))
    return out


def kind_node(kind, adj): return {'R': 'N', 'E': 'E', 'K': 'K', 'F': 'R'}[kind] + ('' if adj else '-')


def mus(pools, adj_p=1 / 3):   # Adjuster in adj_p of the Routers
    return dict(R=adj_p * stt.mean(pools['N']) + (1 - adj_p) * stt.mean(pools['N-']), E=stt.mean(pools['E']), K=stt.mean(pools['K']), F=stt.mean(pools['R']))


def plan_next(L, cur, hp, mu, chooser, rr):
    nxt = node_of(L, cur)['next'] if cur else [x['id'] for x in L[0]]
    if len(nxt) == 1: return nxt[0]
    if chooser == 'novice':
        def v(nid):
            k = node_of(L, nid)['kind']; rw = REWARD[k]
            if k in ('E', 'K') and hp < 15: rw -= 3
            if k in FIGHT and hp < 9: rw -= 2
            if k == 'H' and hp < 21: rw += 2
            return rw + rr.random() * 0.5
        return max(nxt, key=lambda nid: (v(nid), -nid[1]))
    best = None
    for nid in nxt:
        for p in paths_from(L, nid):
            h = hp; rw = 0.0; h_f = None
            for q in p:
                k = node_of(L, q)['kind']; rw += REWARD[k]
                if k == 'H': h = min(RUNHP, h + nr.REST_HEAL)
                if k == 'F': h_f = h
                if k in FIGHT: h -= mu[k]
            ok = h_f >= mu['Fq'] + 1 if (h_f is not None and 'Fq' in mu) else h >= SAFETY     # 'safe' planner: plans as if it must fight the final Rack
            sc = (1 if ok else 0, rw if ok else h, -nid[1])
            if best is None or sc > best[0]: best = (sc, nid)
    return best[1]


def compose(L, hp, draw, mu, chooser, rr, jack, fval, ghost=True):
    """jack: None | (X4, X6): leave after the layer-4 Rack when HP < X4, after layer 6 when HP < X6. Returns a record with the visits."""
    cur = None; fights = []; exited = False; chips = CHIPS0; ncard = NCARD
    rec = dict(extracted=False, ghost_clear=None, ghost_died=None, exit_at=None, reached_final=False, hp_final_in=None, survived=False, died=False, cleared=False,
               died_kind=None, elites=0, k_won=False, k_visited=False, f_cleared=False)
    while True:
        cur = plan_next(L, cur, hp, mu, chooser, rr)
        n = node_of(L, cur); k = n['kind']
        if k == 'H': hp = min(RUNHP, hp + nr.REST_HEAL)
        elif k in FIGHT:
            if k == 'F': rec['reached_final'] = True; rec['hp_final_in'] = hp
            sn = kind_node(k, nr.adj_in(k, n['adj'], 'third')); lost = (fval if k == 'F' else draw(sn)) * (CHIP_F ** chips if chips else 1.0)
            fights.append((k, sn, lost, hp)); hp -= lost
            if not exited:
                if k == 'E': rec['elites'] += 1
                if k == 'K': rec['k_visited'] = True
            if hp <= 0:
                if exited: rec['ghost_died'] = True; rec['ghost_clear'] = False
                else: rec.update(survived=False, died=True, cleared=False, died_kind=k)
                rec['fights'] = fights; return rec
            if k == 'K' and not exited:
                rec['k_won'] = True
                if KCHIP_P >= 1.0 or (KCHIP_P > 0 and rr.random() < KCHIP_P):
                    if BOTH:
                        rec['cards'] = rec.get('cards', 0) + 1
                        if chips < CAP: chips += 1; rec['chips'] = chips - CHIPS0; rec['kchips'] = rec.get('kchips', 0) + 1
                    elif ncard > 0: ncard -= 1; rec['cards'] = rec.get('cards', 0) + 1
                    elif chips < CAP: chips += 1; rec['chips'] = chips - CHIPS0; rec['kchips'] = rec.get('kchips', 0) + 1
            if k == 'E' and not exited and CHIP_P > 0 and rr.random() < CHIP_P:
                if BOTH:
                    rec['cards'] = rec.get('cards', 0) + 1
                    if chips < CAP: chips += 1; rec['chips'] = chips - CHIPS0
                elif ncard > 0: ncard -= 1; rec['cards'] = rec.get('cards', 0) + 1
                elif chips < CAP: chips += 1; rec['chips'] = chips - CHIPS0
        if jack and not exited and k != 'F' and ((k == 'K' and hp < jack[0]) or (n['layer'] == LAST and hp < jack[1])):
            exited = True
            rec.update(survived=True, died=False, cleared=False, extracted=True, exit_at=('K' if k == 'K' else 'L6'))
            if not ghost: rec['fights'] = fights; return rec
        if not n['next']:
            if exited: rec['ghost_clear'] = True; rec['ghost_died'] = False
            else: rec.update(survived=True, died=False, cleared=True, f_cleared=True)
            rec['fights'] = fights; return rec


def runs(pol, pools, jack, n=1000, seed0=1, adj_p=1 / 3, elite_pct=0.0, ghost=True):
    mu = mus(pools, adj_p); rk = pools['R']
    mu['Fq'] = sorted(rk)[int(0.8 * (len(rk) - 1))]
    chooser = 'novice' if pol == 'novice' else 'plan'; out = []
    for s in range(seed0, seed0 + n):
        rr = random.Random(s * 31 + 5)
        L = nr.gen_map(s, 1, elite_pct=elite_pct, adj_third=True, adj_p=adj_p)
        fi = rr.randrange(len(rk))                   # the final Rack's lineup is fixed at launch
        out.append(compose(L, RUNHP, lambda sn: rr.choice(pools[sn]), mu, chooser, rr, jack, rk[fi], ghost))
    return out


def pct(R, f): return round(100 * sum(1 for r in R if f(r)) / len(R), 1)


def summ(R):
    ex = [r for r in R if r['extracted']]
    return dict(survive=pct(R, lambda r: r['survived']), clear=pct(R, lambda r: r['cleared']), extract=pct(R, lambda r: r['extracted']), died=pct(R, lambda r: r['died']),
                leave_K=pct(R, lambda r: r['exit_at'] == 'K'), leave_L6=pct(R, lambda r: r['exit_at'] == 'L6'),
                ghost_clear=round(100 * sum(1 for r in ex if r['ghost_clear']) / len(ex)) if ex else None,
                deaths={k: sum(1 for r in R if r['died'] and r['died_kind'] == k) for k in ('R', 'E', 'K', 'F')},
                fights=round(stt.mean(len(r['fights']) for r in R), 2))


def boot(pol, jack, B=20, n=300):
    base = pools_for(pol); vs = []; cs = []
    for b in range(B):
        rb = random.Random(1000 + b); pb = {sn: [rb.choice(v) for _ in v] for sn, v in base.items()}
        R = runs(pol, pb, jack, n, 5000 + b * n, ghost=False)
        vs.append(pct(R, lambda r: r['survived'])); cs.append(pct(R, lambda r: r['cleared']))
    vs.sort(); cs.sort(); return (vs[1], vs[-2]), (cs[1], cs[-2])


def boot_pl(base, jack, B=20, n=300):
    """5-95 % bootstrap interval of survival over resampled pools (the pools passed in)"""
    vs = []
    for b in range(B):
        rb = random.Random(1000 + b); pb = {sn: [rb.choice(v) for _ in v] for sn, v in base.items()}
        R = runs('greedy', pb, jack, n, 5000 + b * n, ghost=False); vs.append(pct(R, lambda r: r['survived']))
    vs.sort(); return (vs[1], vs[-2])
