"""Bloom retune model (bloom_n1). Copy-extended from full_game_critic/v2_r1/py/bloom2.py.
Event model matches bloom_rules.gd: enter(): gap += 1000 - entry_pace ; end_fight(): gap -= turn_pace*turns.
Latch CAUGHT when gap <= 0 after either event. DOSEs needed = ceil((1-min_gap)/1000) (no clamp, like the critic)."""
import math, random, sys

HEAT_NAMES = ["COOL", "NOTICED", "FLAGGED", "HUNTED", "PURGE"]

# ---------------------------------------------------------------- path generator (shipped map shape)
def draw_turns(rng, kind):
    r = rng.random()
    if kind == "N":   # mean 4.8
        return 4 if r < .35 else (5 if r < .85 else 6)
    if kind == "E":   # mean 5.0
        return 4 if r < .2 else (5 if r < .8 else 6)
    return 5 if r < .25 else (6 if r < .75 else 7)  # Rack mean 6

def gen_path(rng):
    """7 layers. L4 may be the optional Rack / REST / fight; REST guaranteed in L4 or L5; elites L3-6;
    L7 final Rack. Returns list of (kind, turns); kind REST has 0 turns."""
    p = []
    rest_layer = rng.choice([4, 5])
    for L in range(1, 8):
        if L == 7:
            p.append(("R", draw_turns(rng, "R"))); continue
        if L == rest_layer and rng.random() < 0.7:     # player takes the REST 70 % of the time
            p.append(("REST", 0)); continue
        if L == 4 and rng.random() < 0.35:             # optional Rack taken
            p.append(("R", draw_turns(rng, "R"))); continue
        elite = L in (3, 4, 5, 6) and rng.random() < 0.25
        k = "E" if elite else "N"
        p.append((k, draw_turns(rng, k)))
    return p

TYPICAL = [("N", 4.8)] * 4 + [("REST", 0), ("N", 4.8), ("R", 6)]   # E11 fight lengths, 1 REST, final Rack

def make_paths(n=4000, seed=7):
    rng = random.Random(seed)
    return [gen_path(rng) for _ in range(n)]

# ---------------------------------------------------------------- INFECTED adjacency model (option b)
def adjacency_dist(k, trials=6000, seed=11, n_sites=32, deg=3):
    """Random connected-ish site graph (ring + random chords, avg degree ~3.4); k INFECTED grown as a connected
    cluster (raids take paths); a run happens at a random non-infected Site. Returns list of adjacent-infected counts."""
    rng = random.Random(seed + k)
    out = []
    for _ in range(trials):
        adj = {i: set() for i in range(n_sites)}
        for i in range(n_sites):
            j = (i + 1) % n_sites; adj[i].add(j); adj[j].add(i)
        for _c in range(int(n_sites * 0.7)):
            a, b = rng.sample(range(n_sites), 2); adj[a].add(b); adj[b].add(a)
        inf = set()
        if k > 0:
            s = rng.randrange(n_sites); inf.add(s)
            while len(inf) < k:
                frontier = [x for i in inf for x in adj[i] if x not in inf]
                inf.add(rng.choice(frontier))
        runs = [i for i in range(n_sites) if i not in inf]
        r = rng.choice(runs)
        out.append(len(adj[r] & inf))
    return out

# ---------------------------------------------------------------- config + evaluation
class Cfg:
    def __init__(self, name, start, node, turn, heat, infected_mode="all", cap=99, merged=False):
        self.name, self.start, self.node, self.turn, self.heat = name, start, node, turn, heat
        self.mode, self.cap = infected_mode, cap
        self.fixed = False
        self.istep = 0   # mode: all | cap | adj

CURRENT = Cfg("current", [4000, 3500, 3000, 2500], [500, 600, 650, 700], [100]*4, [100, 110, 125, 140, 160])

def run_path(cfg, tier, band, inf_steps, path):
    k = cfg.heat[band]
    pn = cfg.node[tier] * k // 100
    pt = cfg.turn[tier] * k / 100.0
    s0 = cfg.start[tier]
    gap = s0 - inf_steps * (cfg.istep if getattr(cfg, 'fixed', False) else pn)
    mn = gap
    for kind, turns in path:
        gap += 1000 - pn; mn = min(mn, gap)
        if turns:
            gap -= pt * turns; mn = min(mn, gap)
    return mn, s0 - gap, s0     # min gap, closure over the whole run, nominal start gap

def need_of(mn):
    return 0 if mn > 0 else math.ceil((1 - mn) / 1000)

def eff_steps(cfg, inf, adj_sample=None):
    if cfg.mode == "all": return inf
    if cfg.mode == "cap": return min(inf, cfg.cap)
    return min(adj_sample, cfg.cap)

def cell(cfg, tier, band, inf, paths, adjd=None):
    needs = []; clos = []
    for i, p in enumerate(paths):
        a = adjd[i % len(adjd)] if (cfg.mode == "adj" and adjd) else None
        mn, closed, s0 = run_path(cfg, tier, band, eff_steps(cfg, inf, a), p)
        needs.append(need_of(mn)); clos.append(closed / s0)
    n = len(needs)
    return dict(mean=sum(needs)/n, p0=sum(1 for x in needs if x == 0)/n, med=sorted(needs)[n//2],
                p3=sum(1 for x in needs if x >= 3)/n, clos=sum(clos)/n)

def typical_need(cfg, tier, band, inf):
    a = None
    mn, closed, s0 = run_path(cfg, tier, band, eff_steps(cfg, inf, (1 if inf else 0) if cfg.mode == "adj" else None), TYPICAL)
    return need_of(mn), closed / s0

def adj_sets():
    return {k: adjacency_dist(k) for k in (0, 2, 4)}

def table(cfg, paths, adj, label=None, bands=range(5), tiers=range(4)):
    lines = [f"### {label or cfg.name}", "", "mean DOSEs needed (P(none needed)) over random 7-layer paths; `typ` = the critic-style typical path", "",
             "| Tier | Heat band | INFECTED 0 | INFECTED 2 | INFECTED 4 | closed % at 0 inf |", "|---|---|---|---|---|---|"]
    for t in tiers:
        for b in bands:
            cs = []
            for inf in (0, 2, 4):
                c = cell(cfg, t, b, inf, paths, adj[inf] if cfg.mode == "adj" else None)
                tn, _ = typical_need(cfg, t, b, inf)
                cs.append(f"{c['mean']:.2f} ({c['p0']*100:.0f}%) typ {tn}")
            c0 = cell(cfg, t, b, 0, paths, adj[0] if cfg.mode == 'adj' else None)
            lines.append(f"| T{t+1} | {HEAT_NAMES[b]} | " + " | ".join(cs) + f" | {c0['clos']*100:.0f} |")
    return "\n".join(lines)

# targets: (tier, band) -> allowed mean DOSE ranges at inf 0 / 2 / 4
def score(cfg, paths, adj):
    """Return (penalty, dict). Targets (means over paths):
    T1 COOL: inf0 mean<=0.15, closure>=0.5 (typical path), inf4 mean<=0.5
    T2 FLAGGED: inf0 in [0,.5], inf2 <=1.0, inf4 <=1.6
    T3 HUNTED: inf0 <=0.7, inf2 <=1.0 (hard cap), inf4 in [1,2]
    T4 HUNTED: inf0..2 in [0.8,1.6], inf4 in [1.3,2.2]
    Also monotone in heat for T3."""
    pen = 0.0
    def c(t, b, inf):
        a = adj[inf] if cfg.mode == "adj" else None
        return cell(cfg, t, b, inf, paths, a)
    def over(x, hi, w=1.0): return max(0, x - hi) * w
    def under(x, lo, w=1.0): return max(0, lo - x) * w
    r = c(0, 0, 0); pen += over(r["mean"], .15, 4) + under(r["clos"], .5, 6)
    r = c(0, 0, 4); pen += over(r["mean"], .5, 2)
    pen += over(c(1, 2, 0)["mean"], .5) 
    pen += over(c(1, 2, 2)["mean"], 1.0) + over(c(1, 2, 4)["mean"], 1.6)
    pen += over(c(2, 3, 0)["mean"], .7) + over(c(2, 3, 2)["mean"], 1.0, 3) + under(c(2, 3, 4)["mean"], 1.0) + over(c(2, 3, 4)["mean"], 2.0)
    pen += under(c(3, 3, 0)["mean"], .8) + over(c(3, 3, 0)["mean"], 1.6) + over(c(3, 3, 2)["mean"], 1.8) + under(c(3, 3, 4)["mean"], 1.2) + over(c(3, 3, 4)["mean"], 2.3)
    return pen
