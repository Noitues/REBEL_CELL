"""M9 patch of raid.py (all levers off by default = M8 behaviour)."""
import sys
sys.dont_write_bytecode = True
p = 'D:/rc_tmp/combat_concepts/D4_M9/raid.py'; s = open(p).read()


def rep(a, b, cnt=1):
    global s
    assert s.count(a) == cnt, (a[:70], s.count(a)); s = s.replace(a, b)


rep('''def resolve(owned, lines, sentries, ghost, dmg):''', '''def resolve(owned, lines, sentries, ghost, dmg, gates=(), dbl=None, proxy=()):''')
rep('''    st = dict(owned); shield = set(); used = set(); seen = set(); hd = 0; hh = 0''', '''    st = dict(owned); shield = {}; used = set(); seen = set(); hd = 0; hh = 0''')
rep('''                used.add(c); shield.add(c); blocked = True; break
            if c in shield: shield.discard(c); continue''', '''                used.add(c); shield[c] = 2 if c == dbl else 1; blocked = True; break      # M9 (3): the upgraded station card shields its Site for 2 beams
            if shield.get(c):
                shield[c] -= 1; continue''')
rep('''        if not blocked and ln.home and not ghost and hh < HOME_HITS_MAX: hd += dmg; hh += 1   # GDD 7.2: a ROUTE can hit home, once per raid''',
    '''        if not blocked and ln.home and not ghost and hh < HOME_HITS_MAX:   # GDD 7.2: a ROUTE can hit home, once per raid
            if ln.type in gates or (ln.spoke, ln.type) in gates: continue     # M9 (1): a gate sentry guards home against this ROUTE
            hd += max(0, dmg - (1 if any(c in proxy for c in ln.cells) else 0)); hh += 1     # M9 (5): a Proxy Relay (OK) on the ROUTE takes 1 off the hit''')
rep('''        self.lost_since = 0; self.nraid = 0; self.stations = 0; self.camp_cards = []''',
    '''        self.lost_since = 0; self.nraid = 0; self.stations = 0; self.camp_cards = []; self.next_hand = []; self.station_card = STATION_CARD; self.fr = {}; self.proxy = set(); self.post = None''')
rep('''    def reclaim(self, s): self.owned[s] = 'OK'     # a free Firewall Relay; the INFECTED card stays''', '''    def reclaim(self, s):
        self.owned[s] = 'OK'     # a free Firewall Relay; the INFECTED card stays
        if self.lever.get('fr_sentry'): self.fr[s] = self.fr_type(s)

    @staticmethod
    def fr_type(s): return TYPES[SPOKES.index(SPOKE[s]) % 3]      # M9 (5): the Firewall Relay's fixed type (by spoke: a D N E D N E ... ring)

    def lose(self, s):
        self.assets.pop(s, None); self.fr.pop(s, None); self.proxy.discard(s)''')
rep('''d = list(START_DECK) + list(self.home_assets) + [self.assets[s] for s in sorted(self.assets)] + list(self.camp_cards) + [STATION_CARD] * self.stations''',
    '''d = list(START_DECK) + list(self.home_assets) + [self.assets[s] for s in sorted(self.assets)] + list(self.camp_cards) + [self.station_card] * self.stations''')
rep('''    def targets(self, known, cands):
        t = []
        for ln in known + cands:
            for c in ln.cells:
                if self.owned.get(c) in ('OK', 'DOWN'):
                    t.append((c, ln.type)); break
        return sorted(set(t))''', '''    def targets(self, known, cands):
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
        return se, self.gates_of(sentries, known, cands), dbl, px

    def res(self, opt, known, cands, a, hunter, dmg, hand):
        se, gates, dbl, px = self.eff(opt[0], known, cands, hand)
        return resolve(self.owned, self.lines_for(opt, known, cands, a, hunter), se, opt[2], dmg, gates, dbl, px)''')
rep('''        guards = [t for t, v in hand if v == 'GUARD']''', '''        guards = [t for t, v in hand if v in ('GUARD', 'GUARD2')]''')
rep('''        v = sum(cost(self.owned, self.home, self.lines_for(opt, known, cands, a, None), opt[0], opt[2], dmg, h, 1 if opt[2] else 0, f2, wd, bool(self.lever.get('home_noinf'))) for a in range(3)) / 3''',
    '''        if not self.m9(): v = sum(cost(self.owned, self.home, self.lines_for(opt, known, cands, a, None), opt[0], opt[2], dmg, h, 1 if opt[2] else 0, f2, wd, bool(self.lever.get('home_noinf'))) for a in range(3)) / 3
        else: v = sum(self.cost9(self.res(opt, known, cands, a, None, dmg, self._hand), opt, h, f2, wd) for a in range(3)) / 3''')
rep('''    def plan(self, hand, known, cands, dmg):
        best = None''', '''    def m9(self): return bool(self.lever.get('home_gate') or self.fr or self.proxy or any(v == 'GUARD2' for _, v in getattr(self, '_hand', ())))

    def cost9(self, r, opt, h, f2, wd):
        st, hd, hh = r
        out, nt, ndn = close_state(self.owned, st, opt[0], f2)
        c = W_HOME * hd + W_TAKEN * len(nt) + W_INF * (len(nt) + (0 if self.lever.get('home_noinf') else hh)) + wd * len(ndn) + W_HEAT * h + W_KIT * (1 if opt[2] else 0)
        if self.home - hd <= 0: c += W_BREACH
        return c

    def plan(self, hand, known, cands, dmg):
        best = None; self._hand = hand''')
rep('''            for s in fell: self.owned[s] = 'TAKEN'; self.infected += 1; self.assets.pop(s, None)''', '''            for s in fell: self.owned[s] = 'TAKEN'; self.infected += 1; self.lose(s)''')
rep('''            pend = 1 if self.lost_since >= 2 else 0; spent = 0''', '''            pend = 1 if (self.lost_since >= 2 and not lever.get('spread_dose_only')) else 0; spent = 0      # M9 (4): SPREAD only spends DOSEs''')
rep('''        deck = self.deck(); rng.shuffle(deck); hand = deck[:HAND]''', '''        deck = self.deck(); rng.shuffle(deck)
        sure = list(self.next_hand)
        if lever.get('safe_hand') and self.stations: sure.append(self.station_card)       # M9 (5): a Safehouse keeps its station card in hand
        sure = sure[:HAND]; rest = list(deck)
        for c in sure: rest.remove(c)                       # M9 (2): cards won since the last raid are dealt first (a guaranteed draw)
        hand = sure + rest[:HAND - len(sure)]; self.next_hand = []''')
rep('''        st, hd, hh = resolve(self.owned, lines, opt[0], opt[2], dmg)
        out, nt, ndn = close_state(self.owned, st, opt[0], f2)
        # preview == result: the planner's resolution for the real draw is the resolution played
        pv = resolve(self.owned, self.lines_for(opt, known, cands, a, hunter), opt[0], opt[2], dmg)
        assert pv == (st, hd, hh)''', '''        if self.m9(): st, hd, hh = self.res(opt, known, cands, a, hunter, dmg, hand)
        else: st, hd, hh = resolve(self.owned, lines, opt[0], opt[2], dmg)
        out, nt, ndn = close_state(self.owned, st, opt[0], f2)
        # preview == result: the planner's resolution for the real draw is the resolution played
        pv = self.res(opt, known, cands, a, hunter, dmg, hand)
        assert pv == (st, hd, hh)''')
rep('''        for s in nt:
            self.infected += 1; self.assets.pop(s, None)''', '''        for s in nt:
            self.infected += 1; self.lose(s)''')
rep('''home_hits=hh, home_dmg=hd, taken=fell + nt''', '''home_hits=hh, home_dmg=hd, gates=sorted(map(str, self.gates_of(opt[0], known, cands))), routes=sum(1 for l in lines if l.home), taken=fell + nt''')
open(p, 'w').write(s); print('raid.py patched')
