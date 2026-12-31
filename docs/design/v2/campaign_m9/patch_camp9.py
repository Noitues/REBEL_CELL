"""M9 patch of campaign.py (all levers off by default = M8 behaviour)."""
import sys
sys.dont_write_bytecode = True
p = 'D:/rc_tmp/combat_concepts/D4_M9/campaign.py'; s = open(p).read()


def rep(a, b, cnt=1):
    global s
    assert s.count(a) == cnt, (a[:70], s.count(a)); s = s.replace(a, b)


rep('''           BREACH_P={0: 0.70, 1: 0.60, 2: 0.50}, PLAN=(5, 5, 3), BREACH_RANK=3, MAX_RUNS=80, NBANK=600)''',
    '''           BREACH_P={0: 0.70, 1: 0.60, 2: 0.50}, PLAN=(5, 5, 3), BREACH_RANK=3, MAX_RUNS=80, NBANK=600,
           JACK=(9, 9), REFIT_F=0.89, GOOD_F={'N': 0.909, 'N-': 0.915, 'E': 0.825, 'K': 0.825, 'R': 0.740}, FR_T1_COST=10, STAR_W=(2, 2, 4), POOL_MULT=None)
# M9: JACK = (layer-4 Rack, layer-6) jack-out thresholds (0 = no exit there); REFIT_F = a SHIELD -> BULWARK refit's factor on later fights' HP loss
# (B1: both SHIELDs +1 block = x0.78 over FREE SOAK alone at T3, so x0.89 per slice); GOOD_F = lookahead-2 / greedy loss per node on paired seeds
# (a1 pools, M7 Trigger rule, T1: N 24, E 20, R 20 seeds; N- from fx/m1, 80 seeds), applied at every tier (an assumption: no paired look pools at T2+);
# FR_T1_COST = the extra cost of a Firewall Relay (30) over a Relay (20); STAR_W = star reward weights (DOSE, defense card, the 4 others) in the hard-play challenges''')
rep('''MODE_REWARD = {'careful': dict(E=-1.0, K=-1.0), 'plan': {}, 'hungry': dict(E=5.0, K=6.0)}''', '''MODE_REWARD = {'careful': dict(E=-1.0, K=-1.0), 'plan': {}, 'hungry': dict(E=5.0, K=6.0), 'good': {}}''')
rep('''    def __init__(self, n, chip_p=0.0, chip_f=None, kchip_p=0.0, m7=False, capbase=None):
        self.capbase = capbase;''', '''    def __init__(self, n, chip_p=0.0, chip_f=None, kchip_p=0.0, m7=False, capbase=None, good=False):
        self.good = good; self.capbase = capbase;''')
rep('''        return self.pl[k]

    def cell(self, tier, heat, xe, bug, mode, chips0=0, ncard=0):
        reg = 0 if heat < 50 else (1 if heat < 75 else 2)
        k = (tier, reg, xe, bug, mode, chips0, ncard)''', '''        return self.pl[k]

    def scaled(self, tier, bug, refits=0):
        """M9: the pools a run draws from: good-player factors (lookahead-2 / greedy), the Hold-fold factor (POOL_MULT) and SHIELD -> BULWARK refits"""
        pl = self.pools(tier, bug); f = {sn: 1.0 for sn in pl}
        if self.good:
            for sn in f: f[sn] *= CFG['GOOD_F'].get(sn, 1.0)
        if CFG.get('POOL_MULT'):
            for sn in f: f[sn] *= CFG['POOL_MULT'].get(sn, 1.0)
        if refits:
            for sn in f: f[sn] *= CFG['REFIT_F'] ** refits
        if all(v == 1.0 for v in f.values()): return pl
        return {sn: [x * f[sn] for x in v] for sn, v in pl.items()}

    def cell(self, tier, heat, xe, bug, mode, chips0=0, ncard=0, refits=0):
        reg = 0 if heat < 50 else (1 if heat < 75 else 2)
        k = (tier, reg, xe, bug, mode, chips0, ncard, refits)''')
rep('''                self.cache[k] = M.runs2('greedy', self.pools(tier, bug), (9, 9), self.n,''', '''                self.cache[k] = M.runs2('greedy', self.scaled(tier, bug, refits), tuple(CFG['JACK']), self.n,''')
rep('''    def draw(self, rng, tier, heat, xe, bug, mode, chips0=0, ncard=0): return rng.choice(self.cell(tier, heat, min(2, xe), min(2, bug), mode, chips0, ncard))''',
    '''    def draw(self, rng, tier, heat, xe, bug, mode, chips0=0, ncard=0, refits=0): return rng.choice(self.cell(tier, heat, min(2, xe), min(2, bug), mode, chips0, ncard, refits))''')
rep('''    def __init__(self, i): self.id = i; self.rank = 0; self.wounded = False; self.post = None''',
    '''    def __init__(self, i): self.id = i; self.rank = 0; self.wounded = False; self.post = None; self.sockets = 0; self.refits = 0; self.g2 = False''')
rep('''        self.ncards = 0; self.rank_low = 0; self.bugsum = 0; self.nbugrun = 0''', '''        self.ncards = 0; self.rank_low = 0; self.bugsum = 0; self.nbugrun = 0
        self.picks = {'socket': 0, 'refit': 0, 'station': 0}; self.wpend = None; self.wound_down = 0; self.star_cards = 0; self.dealt = 0; self.gate_raids = 0; self.fr_built = 0; self.hh_route = 0''')
# rank-up
rep('''        if not self.lever.get('rank_top') or tier >= op.rank + 1: op.rank += 1       # M7 (c): Rank counts only a clear at the operative's highest open tier (Rank r opens T(r+1))''',
    '''        if not self.lever.get('rank_top') or tier >= op.rank + 1: self.rank_up(op, 'run')       # M7 (c): Rank counts only a clear at the operative's highest open tier (Rank r opens T(r+1))''')
rep('''                self.station_op.rank += 1; self.rank_station += 1''', '''                self.rank_up(self.station_op, 'post'); self.rank_station += 1''')
rep('''                p['op'].rank += 1; self.rank_station += 1''', '''                self.rank_up(p['op'], 'post'); self.rank_station += 1''')
rep('''    def reach_t3(self):''', '''    def rank_up(self, op, via):
        """M9 (3): Rank 2 and Rank 3 each give one choice (lever rank_choice = policy): +1 Firmware socket (capacity), a SHIELD -> BULWARK refit
        (at most 2: the Breaker has 2 SHIELDs) or the upgraded station card (a D GUARD that shields its Site for 2 beams; once).
        Policies: 'socket' (= M8), 'refit', 'station' (each falls back to a socket), 'role' (on post: station card, else refit; running: refit, else socket)."""
        op.rank += 1
        pol = self.lever.get('rank_choice')
        if not pol or op.rank not in (2, 3): return
        if pol == 'role': order = ('station', 'refit', 'socket') if via == 'post' else ('refit', 'socket')
        else: order = (pol, 'socket')
        for c in order:
            if c == 'refit' and op.refits >= 2: continue
            if c == 'station' and op.g2: continue
            if c == 'socket': op.sockets += 1
            elif c == 'refit': op.refits += 1
            else: op.g2 = True
            self.picks[c] += 1; return

    def reach_t3(self):''')
rep('''        chips0 = min(2, max(0, op.rank - 1)) if self.lever.get('rank_sockets') else 0       # M7 (c): Rank 2 / 3 each open a Firmware socket = +1 shot chip''',
    '''        chips0 = min(2, max(0, op.rank - 1)) if self.lever.get('rank_sockets') else 0       # M7 (c): Rank 2 / 3 each open a Firmware socket = +1 shot chip
        if self.lever.get('rank_choice'): chips0 = op.sockets            # M9 (3): only the sockets chosen''')
rep('''        rec = self.bank.draw(self.rng, tier, self.hs.heat, self.extra, bug, self.mode, chips0, ncard); self.extra = 0
        for _ in range(rec.get('cards', 0)): self.city.camp_cards.append(self.card_kind()); self.ncards += 1''',
    '''        rec = self.bank.draw(self.rng, tier, self.hs.heat, self.extra, bug, self.mode, chips0, ncard, op.refits); self.extra = 0
        for _ in range(rec.get('cards', 0)):
            ck = self.card_kind(); self.city.camp_cards.append(ck); self.ncards += 1
            if self.lever.get('deal_next'): self.city.next_hand.append(ck); self.dealt += 1     # M9 (2): dealt into the next raid hand''')
rep('''        nd = sum(1 for _ in won for _s in range(CFG['STAR_SLOTS']) if self.rng.random() < CFG['P_MET'] / CFG['STAR_TYPES'])''',
    '''        if not self.lever.get('star_w'): nd = sum(1 for _ in won for _s in range(CFG['STAR_SLOTS']) if self.rng.random() < CFG['P_MET'] / CFG['STAR_TYPES'])
        else:      # M9 (2): the two hard-play challenges (Trigger hits, Adjuster damage; half the draws) pay DOSE / defense card / other by STAR_W
            nd = 0; wd, wc, wo = CFG['STAR_W']; pm = self.lever.get('p_met', CFG['P_MET'])
            for _ in won:
                for _s in range(CFG['STAR_SLOTS']):
                    if self.rng.random() >= pm: continue
                    hard = self.rng.random() < 0.5; x = self.rng.random()
                    if not hard: nd += x < 1 / CFG['STAR_TYPES']; continue
                    x *= (wd + wc + wo)
                    if x < wd: nd += 1
                    elif x < wd + wc: self.city.camp_cards.append(self.card_kind()); self.star_cards += 1''')
rep('''            self.city.claim(site); self.claimed[tier] += 1''', '''            self.city.claim(site); self.claimed[tier] += 1
            if RD.TIER[site] == 1 and self.lever.get('fr_t1') and self.schem >= CFG['FR_T1_COST']:       # M9 (5): build a Firewall Relay on T1 Sites
                self.schem -= CFG['FR_T1_COST']; self.city.fr[site] = RD.City.fr_type(site); self.fr_built += 1
            if RD.TIER[site] == 1 and self.lever.get('proxy') and not self.city.proxy: self.city.proxy.add(site)       # M9 (5): one Proxy Relay (profile unlock)''')
# raid: wounds
rep('''            if self.station_site in res['taken']: self.station_op.wounded = True; self.wounds += 1
            self.release()''', '''            w = self.lever.get('wound')
            if self.station_site in res['taken'] or (w == 'down' and self.station_site in res.get('down', ())): self.station_op.wounded = True; self.wounds += 1
            if self.station_site in res.get('down', ()): self.wound_down += 1
            if w == 'fall' and self.station_site in res.get('down', ()): self.wpend = (self.station_op, self.station_site)     # M9 (3): wounded if the Site falls
            self.release()''')
rep('''        self.raids += 1; self.reclaimed = False; self.pend = None
        self.city.stations = 1 if self.station_op is not None else 0
        res = self.city.raid(self.rng, self.raids, self.hs.heat, self.lever); self.station_op_pre = self.station_op''',
    '''        self.raids += 1; self.reclaimed = False; self.pend = None
        self.city.stations = 1 if self.station_op is not None else 0
        res = self.city.raid(self.rng, self.raids, self.hs.heat, self.lever); self.station_op_pre = self.station_op
        if self.wpend:          # M9 (3) 'fall': last raid's post Site was left DOWN and fell at this raid's start
            o, st_ = self.wpend; self.wpend = None
            if st_ in res.get('fell', ()) and o in self.ops: o.wounded = True; self.wounds += 1
        if res.get('gates'): self.gate_raids += 1
        self.hh_route += res.get('routes', 0)''')
rep('''        self.station_site = min(live, key=lambda s: (cnt[RD.SPOKE[s]], RD.TIER[s], s))
        self.station_op = min(av, key=lambda o: (o.rank, o.id)); self.stationings += 1''', '''        self.station_site = min(live, key=lambda s: (cnt[RD.SPOKE[s]], RD.TIER[s], s))
        self.station_op = min(av, key=lambda o: (o.rank, o.id)); self.stationings += 1
        self.city.station_card = ('D', 'GUARD2') if self.station_op.g2 else RD.STATION_CARD; self.city.post = self.station_site''')
rep('''    def release(self):
        self.station_op = None; self.station_site = None; self.city.stations = 0''', '''    def release(self):
        self.station_op = None; self.station_site = None; self.city.stations = 0; self.city.post = None''')
rep('''bugsum=self.bugsum, nbugrun=self.nbugrun)''', '''bugsum=self.bugsum, nbugrun=self.nbugrun,
                    picks=dict(self.picks), wound_down=self.wound_down, star_cards=self.star_cards, dealt=self.dealt, gate_raids=self.gate_raids, fr_built=self.fr_built, nfr=len(self.city.fr), dose_end=self.city.doses)''')
open(p, 'w').write(s); print('campaign.py patched')
