"""N1 netrun layer on generated maps (game-v2, Shifting Waves E11 combat).
- gen_map(seed, tier): Python port of the shipped scripts/core/map_generator.gd + map_v2.gd shape (7 layers of 2-4 nodes, single final Rack,
  Racks at layers 4 and 7, one Mainframe in 3-5, about one Elite per layer 3-6, Terminals 25 % of the rest, REST in 4-5 (+ extra by tier),
  WORKSHOP T2+, CACHE). Python's random, not Godot's RNG: the shape and the draw order match, the exact maps do not.
- Fights come from fight pools (fights.py: each fight played once, at hp 999, by its combat policy). A netrun composes pool fights: run HP 30
  carries over, a fight whose loss reaches the HP left kills the operative. The combat policies' choices do not read run HP (greedy and the
  novice never; lookahead-2 only through a loss state it never reaches at hp 999), so a composed run equals the carried run (validate mode).
- Route chooser per policy: greedy / lookahead-2 plan the whole remaining path on their own mean loss per node kind (reward-max path whose
  expected HP at the end stays >= SAFETY, else the path with the most expected HP left); the novice picks myopically (rewarding node, avoids
  Elite / Rack at low HP).
- Extraction (critic change 1): after capturing the layer-4 Rack the operative may JACK OUT when HP < X (the run ends; build + banked haul kept).
"""
import json, random, math
HERE = 'D:/rc_tmp/combat_concepts/D4_M1/t'
MAXHP = 30; REST_HEAL = 9          # GDD 4.2: PATCH heals 30 % of run HP (C9: the GDD wins over config 35 %)
LAYERS = 7; NMIN, NMAX = 2, 4; RACK_LAYERS = (4, 7); MF_LAYERS = (3, 5); ELITE_LAYERS = (3, 6); TERM_RATIO = 0.25
REST_G = (4, 5); REST_X = (3, 6); REST_X_PCT = [0, 15, 35, 35]; REST_MAX = 2; WS_PCT = 90; WS_MIN_TIER = 2; WS_LAYERS = (3, 6)
CACHE_PCT = 60; CACHE_LAYERS = (2, 6)
FIGHT = {'R', 'E', 'K', 'F'}       # Router, Elite Router, layer-4 Rack (plays the Elite lineup), Final Rack (plays the Rack lineup)
REWARD = dict(R=1.0, E=2.0, K=3.0, F=0.0, T=0.6, M=0.8, C=0.8, W=0.5, H=0.3)   # route value per node (calls; the sim has no build)
SAFETY = 6                          # planner: keep the expected HP after the final Rack >= this many pips


def _connect(src, tgt, r):
    """map_generator._connect_layers: monotone non-crossing chains, 1-2 edges per node, every target covered"""
    b = len(tgt); j = 0
    for i in range(len(src)):
        left = len(src) - i - 1
        kmin = max(j, b - 1 - 2 * left); kmax = min(j + 1, b - 1)
        k = kmax if kmin > kmax else r.randint(kmin, kmax)
        src[i]['next'] = [tgt[t]['id'] for t in range(j, k + 1)]
        if left > 0:
            if k + 1 <= b - 1 and (kmin > k or r.randint(0, 1) == 1 or b - 1 - k >= 2 * left): j = k + 1
            else: j = k


def gen_map(seed, tier=1, elite_pct=0.0, adj_third=False, adj_p=1.0 / 3.0):
    """the shipped generator's shape. Node: id (layer, index), layer, index, kind (R E K F T M H W C), next, adj (1-in-3 regime flag)"""
    r = random.Random(seed * 1009 + 7 * tier)
    L = []
    for li in range(LAYERS):
        n = li + 1; size = 1 if n == LAYERS else r.randint(NMIN, NMAX)
        L.append([dict(id=(n, i), layer=n, index=i, kind='R', elite=False, next=[]) for i in range(size)])
    taken = set()

    def free(a, b): return [x for l in L[a - 1:b] for x in l if x['id'] not in taken and not x['elite']]
    for rl in RACK_LAYERS:
        p = L[rl - 1][r.randint(0, len(L[rl - 1]) - 1)]; p['kind'] = 'F' if rl == LAYERS else 'K'; p['elite'] = True; taken.add(p['id'])
    c = free(*MF_LAYERS)
    if c:
        p = c[r.randint(0, len(c) - 1)]; p['kind'] = 'M'; taken.add(p['id'])
    acc = 0.0
    for ln in range(ELITE_LAYERS[0], ELITE_LAYERS[1] + 1):
        here = 1; acc += elite_pct / 100.0
        while acc >= 1.0 - 1e-4:
            here += 1; acc -= 1.0
        for k in range(here):
            f = free(ln, ln)
            if not f: break
            if k >= 1 and sum(1 for x in L[ln - 1] if not x['elite']) <= 1: break
            p = f[r.randint(0, len(f) - 1)]; p['elite'] = True; p['kind'] = 'E'; taken.add(p['id'])
    rest = free(2, LAYERS - 1)
    nterm = int(math.floor(len(rest) * TERM_RATIO + 0.5))     # Godot roundi (half away from zero)
    for _ in range(nterm):
        if not rest: break
        i = r.randint(0, len(rest) - 1); rest[i]['kind'] = 'T'; rest.pop(i)
    for li in range(LAYERS - 1): _connect(L[li], L[li + 1], r)

    # v2 (map_v2.gd): REST, WORKSHOP, CACHE replace Terminal slots (REST falls back to a plain Router)
    def of(kind, a, b): return [x for l in L[max(2, a) - 1:min(LAYERS - 1, b)] for x in l if x['kind'] == kind and not x['elite']]

    def convert(kind, span, fallback, avoid=None):
        tl = {x['layer'] for l in L for x in l if x['kind'] == kind or (avoid and x['kind'] == avoid)}
        cands = of('T', *span)
        if not cands and fallback: cands = of('R', *span)
        op = [x for x in cands if x['layer'] not in tl]
        if not op: return False
        op[r.randint(0, len(op) - 1)]['kind'] = kind; return True
    placed = 0
    if r.randint(1, 100) <= 100 and REST_MAX > 0:
        if convert('H', REST_G, True) or convert('H', REST_X, True): placed += 1
    if r.randint(1, 100) <= REST_X_PCT[min(3, tier - 1)] and placed < REST_MAX: convert('H', REST_X, False)
    if r.randint(1, 100) <= WS_PCT and tier >= WS_MIN_TIER: convert('W', WS_LAYERS, False, 'M')
    if r.randint(1, 100) <= CACHE_PCT: convert('C', CACHE_LAYERS, False)
    for l in L:
        for x in l: x['adj'] = (r.random() < adj_p) if adj_third else True
    return L


def node_of(L, nid): return L[nid[0] - 1][nid[1]]


def paths_from(L, nid):
    n = node_of(L, nid)
    if not n['next']: return [[nid]]
    return [[nid] + p for t in n['next'] for p in paths_from(L, t)]


class Pools:
    """fight pools from fights.jsonl: key (tag, policy, node) -> {seed: HP lost}"""
    def __init__(self, path=HERE + '/fights.jsonl'):
        self.d = {}; self.rows = {}; self.bad = 0
        for line in open(path):
            try: x = json.loads(line)
            except ValueError:            # two pool writers appended at once: that line (one or two fights) is dropped and counted
                self.bad += 1; continue
            self.d.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']
            self.rows.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x

    def get(self, tag, pol, node): return [v for s, v in sorted(self.d.get((tag, pol, node), {}).items())]


def kind_node(kind, adj):
    """map node kind -> sim node ('N' Router, 'E' Elite lineup, 'R' Rack lineup); '-' = no Adjuster"""
    return {'R': 'N', 'E': 'E', 'K': 'E', 'F': 'R'}[kind] + ('' if adj else '-')


def adj_in(kind, flag, regime):
    """is the Adjuster in this fight? 'all' (E11) | 'big' (Elite and Rack only) | 'third' (Elite, Rack, 1 in 3 Routers) | 'none'"""
    if regime == 'all': return True
    if regime == 'big': return kind != 'R'
    if regime in ('third', 'two'): return kind != 'R' or flag      # 'two': Heat 50 / ICE 7, the map flags 2 of 3 Routers
    if regime == 'none': return False
    raise ValueError(regime)


def plan_next(L, cur, hp, mu, chooser, rr, extract_x=None):
    """the next node id from cur's successors. mu: map kind -> expected HP lost (this policy, this regime)."""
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
            h = hp; rw = 0.0; ext = False; h_f = None
            for q in p:
                k = node_of(L, q)['kind']; rw += REWARD[k]
                if k == 'H': h = min(MAXHP, h + REST_HEAL)
                if k == 'F': h_f = h
                if k in FIGHT: h -= mu[k]
                if k == 'K' and extract_x is not None and h < extract_x:
                    ext = True; break
            # risk-aware: arrive at the final Rack (expected HP) above its 80th-percentile loss (mu['Fq']), else plain SAFETY on the end HP
            ok = ext or (h_f >= mu['Fq'] + 1 if 'Fq' in mu and h_f is not None else h >= SAFETY)
            sc = (1 if ok else 0, rw if ok else h, -nid[1])
            if best is None or sc > best[0]: best = (sc, nid)
    return best[1]


def compose(L, hp, draw, mu, chooser, rr, regime, extract_x=None):
    """walk one netrun on map L. draw(sim node) -> HP lost of one pool fight. Returns a run record."""
    cur = None; fights = []; healed = 0; rec = dict(rack4=False, extracted=False, reached_final=False, hp_final_in=None, hp_after_rack4=None)
    while True:
        cur = plan_next(L, cur, hp, mu, chooser, rr, extract_x)
        n = node_of(L, cur); k = n['kind']
        if k == 'H':
            h = min(REST_HEAL, MAXHP - hp); hp += h; healed += h
        elif k in FIGHT:
            if k == 'F': rec['reached_final'] = True; rec['hp_final_in'] = hp
            sn = kind_node(k, adj_in(k, n['adj'], regime)); lost = draw(sn)
            fights.append((k, sn, lost, hp)); hp -= lost
            if hp <= 0:
                rec.update(survived=False, died=True, cleared=False, hp_end=0, fights=fights, healed=healed, died_kind=k); return rec
            if k == 'K':
                rec['rack4'] = True; rec['hp_after_rack4'] = hp
                if extract_x is not None and hp < extract_x:
                    rec.update(survived=True, died=False, cleared=False, extracted=True, hp_end=hp, fights=fights, healed=healed); return rec
        if not n['next']:
            rec.update(survived=True, died=False, cleared=True, hp_end=hp, fights=fights, healed=healed); return rec


def compose_fixed(shape, hp, draw):
    """the old census path (E11): N, N, E, N, REST, R (shape entries are sim nodes or 'H')"""
    fights = []
    for k in shape:
        if k == 'H':
            hp = min(MAXHP, hp + REST_HEAL); continue
        lost = draw(k); fights.append((k, k, lost, hp)); hp -= lost
        if hp <= 0: return dict(survived=False, died=True, cleared=False, hp_end=0, fights=fights, reached_final=k[0] == 'R', hp_final_in=None)
    return dict(survived=True, died=False, cleared=True, hp_end=hp, fights=fights, reached_final=True)
