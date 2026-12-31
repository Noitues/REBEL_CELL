"""M3 raid model: the v2 Infected Tide (GDD 7, 3.3, 4.4) on the Solace City Grid (base links of tools/raid_concepts/g1_geo.py SOL_LINKS;
locked links stay closed). A small model written from the GDD v2 rules, not the G1-G3 oracle (see RESULT). Greedy defender: it sees the known
beams and the 3 sealed candidates (not which 2 are real, nor the hunter), and picks sentries / response / ghost by the least expected cost over
sealed A (uniform over the 3 candidates; B = the corporation's pick of the other two). Pure functions plus the City state; randomness only from
the rng passed in."""
import itertools

LINKS = {
    "home": ["t1_a", "t1_b", "t1_c", "t1_d", "t1_e", "t1_f", "t1_g", "t1_h", "t1_i", "t1_j"],
    "t1_a": ["t2_intel", "scrub_records"], "t1_b": ["t2_breach"], "t1_c": ["t2_virus"], "t1_d": ["t2_d"],
    "t1_e": ["t2_e"], "t1_f": ["t2_f"], "t1_g": ["t2_g"], "t1_h": ["t2_h"], "t1_i": ["purge_camera_logs"], "t1_j": ["wipe_biometrics"],
    "t2_intel": ["t3_core"], "t2_breach": ["t3_b"], "t2_virus": ["t3_c"], "t2_d": ["t3_d"], "t2_e": ["t3_e", "burn_the_ledger"], "t2_f": ["t3_f"],
    "t2_g": ["t3_g"], "t2_h": ["t3_h"], "t3_core": ["core"], "t3_b": ["core"], "t3_c": ["core"], "t3_d": ["core"], "t3_e": ["core"], "t3_f": ["core"],
    "t3_g": ["core"], "t3_h": ["core"]}
SPOKE = {"t1_" + s: s for s in "abcdefghij"}
SPOKE.update({"t2_intel": "a", "t2_breach": "b", "t2_virus": "c", "t2_d": "d", "t2_e": "e", "t2_f": "f", "t2_g": "g", "t2_h": "h", "t3_core": "a",
              "t3_b": "b", "t3_c": "c", "t3_d": "d", "t3_e": "e", "t3_f": "f", "t3_g": "g", "t3_h": "h", "scrub_records": "a", "purge_camera_logs": "i",
              "wipe_biometrics": "j", "burn_the_ledger": "e"})
SITES = sorted(SPOKE)
TIER = {s: int(s[1]) for s in SITES if s[0] == 't' and s[1].isdigit()}
TIER.update({"scrub_records": 1, "purge_camera_logs": 1, "wipe_biometrics": 2, "burn_the_ledger": 3})
OBJ_HEAT = {"scrub_records": -5, "purge_camera_logs": -5, "wipe_biometrics": -8, "burn_the_ledger": -8}
EXPLOITS = ("t2_intel", "t2_breach", "t2_virus")
ADJ = {}
for a, bs in LINKS.items():
    for b in bs: ADJ.setdefault(a, set()).add(b); ADJ.setdefault(b, set()).add(a)
SPOKES = "abcdefghij"; ROUTE_SPOKES = "abcdefgh"          # spokes i, j have no T2 / T3 link to the core: no ROUTE runs there
TYPES = ("D", "N", "E")
KNOWN = (1, 1, 1, 2, 3); HOME_DMG = (5, 10, 13, 29, 43); CLEAN_SCH = (8, 8, 12, 18, 25)
START_DECK = [("D", "GUARD"), ("D", "GUARD"), ("N", "GUARD"), ("N", "GUARD"), ("E", "GUARD"), ("D", "SHIFT"), ("E", "SHIFT"), ("N", "JAM")]
STATION_CARD = ("D", "GUARD")      # the Breaker's station card (GDD 10.x): D GUARD
ASSET_CARDS = [("D", "GUARD"), ("N", "JAM"), ("E", "SHIFT")]   # Turret, ICE Lock, Decoy
HOME_HITS_MAX = 1
PROXY_CUT = [None]          # M10 RD8: [None] = M9 (-1), ['half'] = a Proxy Relay halves the home hit (set by City.raid from the lever)
HAND = 5; MAX_PLACED = 2; GHOST_HEAT = 5; RESP_HEAT = 2; KIT = 2; EARLY_RAIDS = 4; HOME_MAX = 50; HOME_SLOTS = 2
W_HOME = 1.0; W_TAKEN = 10.0; W_INF = 8.0; W_DOWN = 3.0; W_HEAT = 1.0; W_KIT = 8.0; W_BREACH = 1000.0


def band(h): return 0 if h < 25 else 1 if h < 50 else 2 if h < 75 else 3 if h < 100 else 4


def spoke_cells(x, route):
    """cells of a line on spoke x in scan order (core side first). A ROUTE runs t3, t2, t1 and then home; a STREET hits every Site on the spoke."""
    cs = [s for s in SITES if SPOKE[s] == x]
    if route: cs = [s for s in cs if s not in OBJ_HEAT]
    return tuple(sorted(cs, key=lambda s: (-TIER[s], s)))


class Line:
    __slots__ = ('kind', 'spoke', 'type', 'cells', 'home')

    def __init__(s, kind, spoke, typ):
        s.kind = kind; s.spoke = spoke; s.type = typ; s.cells = spoke_cells(spoke, kind == 'ROUTE'); s.home = kind == 'ROUTE'

    def key(s): return (s.kind, s.spoke, s.type)


def bend(ln, x2):
    return Line(ln.kind, x2, ln.type)


def resolve(owned, lines, sentries, ghost, dmg, gates=(), dbl=None, proxy=()):
    """lines in resolution order; sentries {site: type}. Returns (state after hits, home damage, home hits, sentried sites).
    A sentry of the line's type blocks it and shields its Site from the next beam; otherwise a live unshielded Site is hit (OK -> DOWN -> TAKEN).
    A ROUTE that is not blocked hits home (the ghost blocks every home hit this raid)."""
    st = dict(owned); shield = {}; used = set(); seen = set(); hd = 0; hh = 0
    for ln in lines:
        blocked = False
        for c in ln.cells:
            v = st.get(c)
            if v not in ('OK', 'DOWN'): continue
            if (sentries.get(c) == ln.type or sentries.get(c) == '*') and c not in used:      # M10 RD8: '*' = a wild sentry (any type)
                used.add(c); shield[c] = 2 if c == dbl else 1; blocked = True; break      # M9 (3): the upgraded station card shields its Site for 2 beams
            if shield.get(c):
                shield[c] -= 1; continue
            if c in seen: continue                      # a Site is hit at most once per raid (solace_tide_rules.scan)
            seen.add(c); st[c] = 'DOWN' if v == 'OK' else 'TAKEN'
        if not blocked and ln.home and not ghost and hh < HOME_HITS_MAX:   # GDD 7.2: a ROUTE can hit home, once per raid
            if ln.type in gates or (ln.spoke, ln.type) in gates: continue     # M9 (1): a gate sentry guards home against this ROUTE
            hd += max(0, dmg - ((dmg // 2 if PROXY_CUT[0] == 'half' else 1) if any(c in proxy for c in ln.cells) else 0)); hh += 1     # M9 (5): a Proxy Relay (OK) on the ROUTE takes 1 off the hit (M10: or half)
    return st, hd, hh


def close_state(owned, st, sentries, f2=False):
    """the fall rule: every DOWN Site becomes TAKEN unless a sentry stood on it this raid.
    M6 F2: nothing falls at the close; a Site still DOWN at the NEXT raid's start falls then (City.raid), so a hit Site just stays DOWN here"""
    out = dict(st)
    for s, v in st.items():
        if v == 'DOWN' and s not in sentries and not f2: out[s] = 'TAKEN'
    newly_taken = sorted(s for s in out if out[s] == 'TAKEN' and owned.get(s) != 'TAKEN')
    newly_down = sorted(s for s in out if out[s] == 'DOWN' and owned.get(s) == 'OK')
    return out, newly_taken, newly_down


def cost(owned, home, lines, sentries, ghost, dmg, heat_add, kit_used, f2=False, w_down=W_DOWN, noinf=False):
    st, hd, hh = resolve(owned, lines, sentries, ghost, dmg)
    out, nt, ndn = close_state(owned, st, sentries, f2)
    c = W_HOME * hd + W_TAKEN * len(nt) + W_INF * (len(nt) + (0 if noinf else hh)) + w_down * len(ndn) + W_HEAT * heat_add + W_KIT * kit_used
    if home - hd <= 0: c += W_BREACH
    return c


class City:
    def __init__(self, lever=None):
        self.lever = lever or {}
        self.owned = {}; self.assets = {}; self.home_assets = []; self.doses = 0; self.infected = 0; self.home = HOME_MAX; self.kit = self.lever.get('kit', KIT)
        self.lost_since = 0; self.nraid = 0; self.stations = 0; self.camp_cards = []; self.next_hand = []; self.station_card = STATION_CARD; self.fr = {}; self.proxy = set(); self.post = None
        self.reveal = 0; self.force_dmg = None; self.gain_step = None; self._a = None; self._hunter = None      # M10: reveals bought for this raid, Core retaliation home hit, Heat-gained step      # M7: typed defense cards won at Elites / layer-4 Racks (kept for the campaign)

    def live(self): return [s for s, v in self.owned.items() if v in ('OK', 'DOWN')]

    def claim(self, s): self.owned[s] = 'OK'

    def reclaim(self, s):
        self.owned[s] = 'OK'     # a free Firewall Relay; the INFECTED card stays
        if self.lever.get('fr_sentry'): self.fr[s] = self.fr_type(s)

    @staticmethod
    def fr_type(s): return TYPES[SPOKES.index(SPOKE[s]) % 3]      # M9 (5): the Firewall Relay's fixed type (by spoke: a D N E D N E ... ring)

    def lose(self, s):
        self.assets.pop(s, None); self.fr.pop(s, None); self.proxy.discard(s)

    def add_asset(self, rng):
        card = ASSET_CARDS[rng.randrange(3)]
        if len(self.home_assets) < HOME_SLOTS: self.home_assets.append(card); return True
        for s in sorted(self.live()):
            if s not in self.assets: self.assets[s] = card; return True
        return False

    def healthy(self): return len(START_DECK) + len(self.home_assets) + len(self.assets) + self.doses + self.stations + len(self.camp_cards)

    def count(self, card):
        """copies of a card in the standing defense deck (start deck, home and Site assets, campaign cards; not the station card)"""
        return sum(1 for c in list(START_DECK) + list(self.home_assets) + list(self.assets.values()) + list(self.camp_cards) if c == card)

    def deck(self):
        d = list(START_DECK) + list(self.home_assets) + [self.assets[s] for s in sorted(self.assets)] + list(self.camp_cards) + [self.station_card] * self.stations
        cap = self.lever.get('inf_hand_cap')
        ni = self.infected if cap is None else min(cap, self.infected)      # M5: at most `cap` INFECTED are dealt into the raid deck; the rest stay in the city (CITY LOST still counts them)
        return d + [("-", "DOSE")] * self.doses + [("-", "INFECTED")] * ni

    # ---------------------------------------------------------------- the raid
    def draw_lines(self, rng, idx, heat):
        b = band(heat); nk = KNOWN[b] + self.lever.get('known_plus', 0)
        if self.gain_step is not None and self.lever.get('raid_gain') in ('known', 'both'): nk = KNOWN[self.gain_step] + self.lever.get('known_plus', 0)      # M10 HT5
        live = set(self.live())
        cnt = {x: sum(1 for s in live if SPOKE[s] == x) for x in SPOKES}
        known = []
        if idx <= EARLY_RAIDS:
            pool = [x for x in ROUTE_SPOKES if cnt[x] > 0] or list(ROUTE_SPOKES)
            rng.shuffle(pool); pool = (pool * 3)[:nk]
            known = [Line('ROUTE', x, TYPES[rng.randrange(3)]) for x in pool]
        else:
            order = sorted(SPOKES, key=lambda x: (-cnt[x], rng.random()))
            known = [Line('STREET', x, TYPES[rng.randrange(3)]) for x in (order * 3)[:nk]]
        rorder = sorted(ROUTE_SPOKES, key=lambda x: (-cnt[x], rng.random()))[:3]
        ts = list(TYPES); rng.shuffle(ts)
        cands = [Line('ROUTE', x, t) for x, t in zip(rorder, ts)]
        a = rng.randrange(3)
        hp = [x for x in SPOKES if cnt[x] > 0] or list(SPOKES)
        hunter = Line('STREET', hp[rng.randrange(len(hp))], TYPES[rng.randrange(3)])
        return known, cands, a, hunter

    @staticmethod
    def b_of(cands, a, owned):
        """sealed B: the corporation's pick of the two candidates left (the one through more live owned Sites; ties by spoke id)"""
        rest = [i for i in range(3) if i != a]
        live = lambda ln: sum(1 for c in ln.cells if owned.get(c) in ('OK', 'DOWN'))
        return max(rest, key=lambda i: (live(cands[i]), -ord(cands[i].spoke)))

    def targets(self, known, cands):
        t = []
        for ln in known + cands:
            for c in ln.cells:
                if self.owned.get(c) in ('OK', 'DOWN'):
                    t.append((c, ln.type)); break
        g = self.lever.get('home_gate')
        if g:          # M9 (1): a sentry may stand on the last owned Site before home on any of this raid's ROUTEs (a gate)
            for ln in known + cands:
                if not ln.home: continue
                last = [c for c in ln.cells if self.owned.get(c) in ('OK', 'DOWN')]
                if last: t += [(last[-1], x) for x in TYPES] if g == 'type' else [(last[-1], ln.type)]
        return sorted(set(t))

    def gates_of(self, sentries, known, cands):
        """M9 (1): the home gates the placed sentries make. 'type': a sentry on the last owned Site before home on one of this raid's ROUTEs
        guards home against every ROUTE of its type. 'line': only against the ROUTE(s) it stands last on, when the types match."""
        g = self.lever.get('home_gate')
        if not g or not sentries: return frozenset()
        out = set()
        for ln in known + cands:
            if not ln.home: continue
            last = [c for c in ln.cells if self.owned.get(c) in ('OK', 'DOWN')]
            if not last or last[-1] not in sentries: continue
            t = sentries[last[-1]]
            if g == 'type': out.add(t)
            elif t == ln.type: out.add((ln.spoke, t))
        return frozenset(out)

    def eff(self, sentries, known, cands, hand):
        """M9: the sentries in play (placed ones over the Firewall Relays' fixed ones), the gates, the double-shield Site and the Proxy Relays"""
        se = {s: t for s, t in self.fr.items() if self.owned.get(s) == 'OK'}       # a DOWN node loses its effect (GDD 3.3)
        se.update(sentries)
        dbl = None
        if any(v == 'GUARD2' for _, v in hand):
            ds = sorted(c for c, t in sentries.items() if t == 'D')
            if ds: dbl = self.post if self.post in ds else ds[0]
        px = frozenset(s for s in self.proxy if self.owned.get(s) == 'OK')
        gt = self.gates_of(sentries, known, cands)
        if dbl is not None and self.lever.get('g2_gate'): gt = gt | frozenset({'D'})      # M10 HQ4: the upgraded station card guards home against D ROUTEs wherever it stands
        return se, gt, dbl, px

    def res(self, opt, known, cands, a, hunter, dmg, hand):
        se, gates, dbl, px = self.eff(opt[0], known, cands, hand)
        return resolve(self.owned, self.lines_for(opt, known, cands, a, hunter), se, opt[2], dmg, gates, dbl, px)

    @staticmethod
    def fits(combo, guards):
        if len(set(c for c, _ in combo)) < len(combo): return False
        need = {}
        for _, t in combo: need[t] = need.get(t, 0) + 1
        if '*' in guards: return sum(max(0, n - guards.count(t)) for t, n in need.items()) <= guards.count('*')      # M10 RD8: a wild guard covers any type
        return all(guards.count(t) >= n for t, n in need.items())

    def options(self, hand, known, cands, stage, base=None):
        """staged option list. stage 1: sentries (up to 2) x ghost under HOLD. stage 2: each response on top of the stage-1 pick
        (SHIFT: bend one known beam to a neighbouring spoke; JAM; JAM_B; DEPLOY: one more sentry)."""
        guards = [t for t, v in hand if v in ('GUARD', 'GUARD2')]; has_shift = any(v == 'SHIFT' for _, v in hand); has_jam = any(v == 'JAM' for _, v in hand)
        tg = self.targets(known, cands); out = []
        if stage == 1:
            for k in range(0, self.lever.get('max_placed', MAX_PLACED) + 1):
                for combo in itertools.combinations(tg, k):
                    if not self.fits(combo, guards): continue
                    for g in ([False, True] if self.kit > 0 else [False]):
                        out.append(({c: t for c, t in combo}, 'HOLD', g, None))
            return out
        sen, _, g, _ = base
        if has_shift:
            for i, ln in enumerate(known):
                j = SPOKES.index(ln.spoke)
                for x2 in sorted({SPOKES[(j - 1) % 10], SPOKES[(j + 1) % 10]}):
                    if ln.kind == 'ROUTE' and x2 not in ROUTE_SPOKES: continue
                    out.append((sen, 'SHIFT', g, (i, x2)))
        if has_jam:
            out.append((sen, 'JAM', g, None))
            if not self.lever.get('no_deploy_jamb'): out.append((sen, 'JAM_B', g, None))
        if len(sen) == self.lever.get('max_placed', MAX_PLACED) and not self.lever.get('no_deploy_jamb'):
            for c, t in tg:
                combo = tuple(sorted(sen.items())) + ((c, t),)
                if self.fits(combo, guards): out.append((dict(combo), 'DEPLOY', g, None))
        return out

    def lines_for(self, opt, known, cands, a, hunter):
        sen, r, g, bd = opt
        kn = list(known)
        if bd is not None: kn[bd[0]] = bend(kn[bd[0]], bd[1])
        b = self.b_of(cands, a, self.owned)
        if r == 'JAM_B': b = [i for i in range(3) if i not in (a, b)][0]
        cb = cands[b]
        if self.lever.get('b_street'): cb = Line('STREET', cb.spoke, cb.type)      # M4 option (b): sealed B never a ROUTE
        ls = kn + [cands[a], cb]
        if hunter is not None and r != 'JAM': ls.append(hunter)
        return ls

    def heat_of(self, opt):
        sen, r, g, bd = opt
        return (RESP_HEAT if r != 'HOLD' else 0) + (GHOST_HEAT if g else 0)

    def ev(self, opt, known, cands, dmg):
        h = self.heat_of(opt)
        f2 = self.lever.get('fall') == 'F2'; wd = self.lever.get('w_down', W_DOWN)
        aa = range(3) if self._a is None else (self._a,)          # M10 RD9: a revealed sealed A (B follows by the printed rule) is planned exactly
        hu = self._hunter
        if not self.m9(): v = sum(cost(self.owned, self.home, self.lines_for(opt, known, cands, a, hu), opt[0], opt[2], dmg, h, 1 if opt[2] else 0, f2, wd, bool(self.lever.get('home_noinf'))) for a in aa) / len(aa)
        else: v = sum(self.cost9(self.res(opt, known, cands, a, hu, dmg, self._hand), opt, h, f2, wd) for a in aa) / len(aa)
        if opt[1] == 'JAM' and hu is None: v -= W_TAKEN * 0.5          # the hunter is unseen: JAM is worth about half a Site to the planner (M10: a revealed hunter is planned exactly)
        return v

    def m9(self): return bool(self.lever.get('home_gate') or self.fr or self.proxy or any(v == 'GUARD2' for _, v in getattr(self, '_hand', ())))

    def cost9(self, r, opt, h, f2, wd):
        st, hd, hh = r
        out, nt, ndn = close_state(self.owned, st, opt[0], f2)
        c = W_HOME * hd + W_TAKEN * len(nt) + W_INF * (len(nt) + (0 if self.lever.get('home_noinf') else hh)) + wd * len(ndn) + W_HEAT * h + W_KIT * (1 if opt[2] else 0)
        if self.home - hd <= 0: c += W_BREACH
        return c

    def plan(self, hand, known, cands, dmg):
        best = None; self._hand = hand
        for stage in (1, 2):
            for opt in self.options(hand, known, cands, stage, best[1] if best else None):
                key = (round(self.ev(opt, known, cands, dmg), 6), len(opt[0]), opt[1], opt[2], str(sorted(opt[0].items())), str(opt[3]))
                if best is None or key < best[0]: best = (key, opt)
        return best[1]

    def raid(self, rng, idx, heat, lever=None):
        lever = lever or self.lever; self.nraid = idx; b = band(heat)
        hb = b
        if self.gain_step is not None and lever.get('raid_gain') in ('home', 'both'): hb = self.gain_step          # M10 HT5: home hit from the Heat gained since the last raid
        elif self.gain_step is not None and lever.get('raid_gain') == 'home_floor': hb = max(self.gain_step, b - 1)
        dmg = int(round((lever['home_table'][hb] if 'home_table' in lever else HOME_DMG[hb]) * lever.get('home_mult', 1.0))) + lever.get('home_plus', 0)
        if self.force_dmg is not None: dmg = self.force_dmg          # M10 NR6: the Core retaliation raid's home hit
        PROXY_CUT[0] = lever.get('proxy_cut')
        log = dict(spread=0, doses_spent=0)
        # 0. (M6 F2) a Site still DOWN at this raid's start falls now: it was not repaired at HQ since the last raid
        f2 = lever.get('fall') == 'F2'; fell = []
        if f2:
            fell = sorted(s for s, v in self.owned.items() if v == 'DOWN')
            for s in fell: self.owned[s] = 'TAKEN'; self.infected += 1; self.lose(s)
            self.lost_since += len(fell)
        # 1. SPREAD (every raid after the first)
        if idx >= 2:
            pend = 1 if (self.lost_since >= 2 and not lever.get('spread_dose_only')) else 0; spent = 0      # M9 (4): SPREAD only spends DOSEs
            if pend and self.doses > 0: self.doses -= 1; spent += 1; pend = 0
            self.infected += pend; log['spread'] = pend
            while spent < 2 and self.doses > 0 and self.infected > 0: self.doses -= 1; self.infected -= 1; spent += 1
            log['doses_spent'] = spent
        # 2. lines, 3. hand
        known, cands, a, hunter = self.draw_lines(rng, idx, heat)
        deck = self.deck(); rng.shuffle(deck)
        sure = list(self.next_hand)
        if lever.get('safe_hand') and self.stations: sure.append(self.station_card)       # M9 (5): a Safehouse keeps its station card in hand
        sure = sure[:HAND]; rest = list(deck)
        for c in sure: rest.remove(c)                       # M9 (2): cards won since the last raid are dealt first (a guaranteed draw)
        hand = sure + rest[:HAND - len(sure)]; self.next_hand = []
        # 4-5. plan + response (greedy defender)
        self._a = a if self.reveal >= 1 else None; self._hunter = hunter if self.reveal >= 2 else None      # M10 RD9: reveals bought with stars
        opt = self.plan(hand, known, cands, dmg)
        self._a = None; self._hunter = None
        lines = self.lines_for(opt, known, cands, a, hunter)
        if self.m9(): st, hd, hh = self.res(opt, known, cands, a, hunter, dmg, hand)
        else: st, hd, hh = resolve(self.owned, lines, opt[0], opt[2], dmg)
        out, nt, ndn = close_state(self.owned, st, opt[0], f2)
        # preview == result: the planner's resolution for the real draw is the resolution played
        pv = self.res(opt, known, cands, a, hunter, dmg, hand)
        assert pv == (st, hd, hh)
        changed = bool(nt or ndn)
        heat_add = self.heat_of(opt)
        if opt[2]: self.kit -= 1
        self.home -= hd
        if not lever.get('home_noinf'): self.infected += hh      # M7 (b): a home hit costs integrity only
        for s in nt:
            self.infected += 1; self.lose(s)
        self.owned = out; self.lost_since = len(nt)
        breached = self.home <= 0
        cr = self.lever.get('clean_rule')
        if cr == 'sites': clean = not nt                                    # M5: clean = no Site newly TAKEN (home hits and DOWN Sites allowed); under F2 this is always true (a Site is hit once per raid)
        elif cr == 'le2': clean = (not nt) and len(ndn) <= self.lever.get('clean_max_down', 2)      # M6: no Site lost and at most 2 newly DOWN
        elif cr == 'mended': clean = (not nt) and not ndn                   # M6: paid at once only if no Site was hit; otherwise Camp pays when HQ has mended every Site this raid set DOWN
        else: clean = (hd == 0 and not changed)
        tier = 'BREACHED' if breached else 'DAMAGED' if hd > 0 else 'SITES LOST' if (len(ndn) >= 2 or nt) else 'HOLDS'
        city_lost = (not breached) and self.infected > self.healthy()
        if lever.get('city_lost_n'): city_lost = (not breached) and self.infected >= lever['city_lost_n']      # M10 RD4: a fixed INFECTED count; DOSEs do not count
        self.force_dmg = None; self.gain_step = None; rv = self.reveal; self.reveal = 0
        return dict(tier=tier, breached=breached, city_lost=city_lost, clean=clean, clean_sch=int(round(CLEAN_SCH[b] * lever.get('clean_mult', 1.0))) if clean else 0, clean_val=int(round(CLEAN_SCH[b] * lever.get('clean_mult', 1.0))), heat=heat_add, ghost=1 if opt[2] else 0,
                    home_hits=hh, home_dmg=hd, gates=sorted(map(str, self.gates_of(opt[0], known, cands))), routes=sum(1 for l in lines if l.home), taken=fell + nt, nt=nt, fell=fell, tight=(not nt and not ndn), down=ndn, resp=opt[1], sentries=len(opt[0]), hand=hand, lines=[l.key() for l in lines], log=log, reveal=rv, dmg=dmg)
