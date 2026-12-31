"""M10 patch of campaign.py / raid.py / m1_core.py (every M10 lever off by default = M9 behaviour). Run once on the M9 copy.
Levers (campaign lever dict unless noted):
  reveal: 'star' | 'flaw' | 'flawEK'  (RD9) stars earned since the last raid buy sealed-line reveals in PLAN; reveal_cap (2), reveal_price (1);
          rack_reveal: each layer-4 Rack won adds one reveal (CP7, a hungry-only reward)
  city_lost_n: N (RD4) CITY LOST when INFECTED held at a raid close >= N (DOSEs do not count); clean_first: HQ CLEANs first while INFECTED >= N - 1
  raid_gain: 'home' | 'known' | 'both' | 'home_floor' (HT5) raid strength step from the Heat gained since the last raid (CFG GAIN_CUTS)
  core_retal: True (NR6) a failed breach queues a Core retaliation raid at once, home hit CFG CORE_DMG
  g2_gate: True (HQ4) the upgraded station card also guards home (gate of its type) wherever it stands; CFG SOCKET_CHIP: a socket comes with a chip
  rank_choice 'role2': post -> station card, Rank 2 by running -> socket, Rank 3 by running -> refit
  safe_wild: True (RD8) the Safehouse's station card is a sentry of any type; proxy_cut: 'half' (RD8) a Proxy Relay halves the home hit
  CFG ELITE_SCH / K_SCH: Schematics per Elite / layer-4 Rack won (HT5 / CP7 hungry payoff); CFG BOTH: an Elite / layer-4 Rack offer gives the card AND the chip
"""
import sys
sys.dont_write_bytecode = True
D = 'D:/rc_tmp/combat_concepts/D4_M10/'


def patch(fn, reps):
    p = D + fn; s = open(p).read()
    assert 'M10' not in s, fn + ' already patched'
    for a, b in reps:
        assert s.count(a) == 1, (fn, a[:80], s.count(a)); s = s.replace(a, b)
    open(p, 'w').write(s)


# ------------------------------------------------------------------ m1_core
patch('m1_core.py', [
    ('''NCARD = 0        # M7''', '''BOTH = False     # M10: an Elite / layer-4 Rack offer gives the typed defense card AND the chip
NCARD = 0        # M7'''),
    ('''                if KCHIP_P >= 1.0 or (KCHIP_P > 0 and rr.random() < KCHIP_P):
                    if ncard > 0: ncard -= 1; rec['cards'] = rec.get('cards', 0) + 1''',
     '''                if KCHIP_P >= 1.0 or (KCHIP_P > 0 and rr.random() < KCHIP_P):
                    if BOTH:
                        rec['cards'] = rec.get('cards', 0) + 1
                        if chips < CAP: chips += 1; rec['chips'] = chips - CHIPS0; rec['kchips'] = rec.get('kchips', 0) + 1
                    elif ncard > 0: ncard -= 1; rec['cards'] = rec.get('cards', 0) + 1'''),
    ('''            if k == 'E' and not exited and CHIP_P > 0 and rr.random() < CHIP_P:
                if ncard > 0: ncard -= 1; rec['cards'] = rec.get('cards', 0) + 1''',
     '''            if k == 'E' and not exited and CHIP_P > 0 and rr.random() < CHIP_P:
                if BOTH:
                    rec['cards'] = rec.get('cards', 0) + 1
                    if chips < CAP: chips += 1; rec['chips'] = chips - CHIPS0
                elif ncard > 0: ncard -= 1; rec['cards'] = rec.get('cards', 0) + 1'''),
])

# ------------------------------------------------------------------ raid
patch('raid.py', [
    ('''            if sentries.get(c) == ln.type and c not in used:''',
     '''            if (sentries.get(c) == ln.type or sentries.get(c) == '*') and c not in used:      # M10 RD8: '*' = a wild sentry (any type)'''),
    ('''            hd += max(0, dmg - (1 if any(c in proxy for c in ln.cells) else 0)); hh += 1     # M9 (5): a Proxy Relay (OK) on the ROUTE takes 1 off the hit''',
     '''            hd += max(0, dmg - ((dmg // 2 if PROXY_CUT[0] == 'half' else 1) if any(c in proxy for c in ln.cells) else 0)); hh += 1     # M9 (5): a Proxy Relay (OK) on the ROUTE takes 1 off the hit (M10: or half)'''),
    ('''HOME_HITS_MAX = 1''', '''HOME_HITS_MAX = 1
PROXY_CUT = [None]          # M10 RD8: [None] = M9 (-1), ['half'] = a Proxy Relay halves the home hit (set by City.raid from the lever)'''),
    ('''        self.lost_since = 0; self.nraid = 0; self.stations = 0; self.camp_cards = []; self.next_hand = []; self.station_card = STATION_CARD; self.fr = {}; self.proxy = set(); self.post = None''',
     '''        self.lost_since = 0; self.nraid = 0; self.stations = 0; self.camp_cards = []; self.next_hand = []; self.station_card = STATION_CARD; self.fr = {}; self.proxy = set(); self.post = None
        self.reveal = 0; self.force_dmg = None; self.gain_step = None; self._a = None; self._hunter = None      # M10: reveals bought for this raid, Core retaliation home hit, Heat-gained step'''),
    ('''        b = band(heat); nk = KNOWN[b] + self.lever.get('known_plus', 0)''',
     '''        b = band(heat); nk = KNOWN[b] + self.lever.get('known_plus', 0)
        if self.gain_step is not None and self.lever.get('raid_gain') in ('known', 'both'): nk = KNOWN[self.gain_step] + self.lever.get('known_plus', 0)      # M10 HT5'''),
    ('''        if any(v == 'GUARD2' for _, v in hand):
            ds = sorted(c for c, t in sentries.items() if t == 'D')
            if ds: dbl = self.post if self.post in ds else ds[0]
        px = frozenset(s for s in self.proxy if self.owned.get(s) == 'OK')
        return se, self.gates_of(sentries, known, cands), dbl, px''',
     '''        if any(v == 'GUARD2' for _, v in hand):
            ds = sorted(c for c, t in sentries.items() if t == 'D')
            if ds: dbl = self.post if self.post in ds else ds[0]
        px = frozenset(s for s in self.proxy if self.owned.get(s) == 'OK')
        gt = self.gates_of(sentries, known, cands)
        if dbl is not None and self.lever.get('g2_gate'): gt = gt | frozenset({'D'})      # M10 HQ4: the upgraded station card guards home against D ROUTEs wherever it stands
        return se, gt, dbl, px'''),
    ('''    @staticmethod
    def fits(combo, guards):
        if len(set(c for c, _ in combo)) < len(combo): return False
        need = {}
        for _, t in combo: need[t] = need.get(t, 0) + 1
        return all(guards.count(t) >= n for t, n in need.items())''',
     '''    @staticmethod
    def fits(combo, guards):
        if len(set(c for c, _ in combo)) < len(combo): return False
        need = {}
        for _, t in combo: need[t] = need.get(t, 0) + 1
        if '*' in guards: return sum(max(0, n - guards.count(t)) for t, n in need.items()) <= guards.count('*')      # M10 RD8: a wild guard covers any type
        return all(guards.count(t) >= n for t, n in need.items())'''),
    ('''        if not self.m9(): v = sum(cost(self.owned, self.home, self.lines_for(opt, known, cands, a, None), opt[0], opt[2], dmg, h, 1 if opt[2] else 0, f2, wd, bool(self.lever.get('home_noinf'))) for a in range(3)) / 3
        else: v = sum(self.cost9(self.res(opt, known, cands, a, None, dmg, self._hand), opt, h, f2, wd) for a in range(3)) / 3
        if opt[1] == 'JAM': v -= W_TAKEN * 0.5          # the hunter is unseen: JAM is worth about half a Site to the planner''',
     '''        aa = range(3) if self._a is None else (self._a,)          # M10 RD9: a revealed sealed A (B follows by the printed rule) is planned exactly
        hu = self._hunter
        if not self.m9(): v = sum(cost(self.owned, self.home, self.lines_for(opt, known, cands, a, hu), opt[0], opt[2], dmg, h, 1 if opt[2] else 0, f2, wd, bool(self.lever.get('home_noinf'))) for a in aa) / len(aa)
        else: v = sum(self.cost9(self.res(opt, known, cands, a, hu, dmg, self._hand), opt, h, f2, wd) for a in aa) / len(aa)
        if opt[1] == 'JAM' and hu is None: v -= W_TAKEN * 0.5          # the hunter is unseen: JAM is worth about half a Site to the planner (M10: a revealed hunter is planned exactly)'''),
    ('''        dmg = int(round((lever['home_table'][b] if 'home_table' in lever else HOME_DMG[b]) * lever.get('home_mult', 1.0))) + lever.get('home_plus', 0)''',
     '''        hb = b
        if self.gain_step is not None and lever.get('raid_gain') in ('home', 'both'): hb = self.gain_step          # M10 HT5: home hit from the Heat gained since the last raid
        elif self.gain_step is not None and lever.get('raid_gain') == 'home_floor': hb = max(self.gain_step, b - 1)
        dmg = int(round((lever['home_table'][hb] if 'home_table' in lever else HOME_DMG[hb]) * lever.get('home_mult', 1.0))) + lever.get('home_plus', 0)
        if self.force_dmg is not None: dmg = self.force_dmg          # M10 NR6: the Core retaliation raid's home hit
        PROXY_CUT[0] = lever.get('proxy_cut')'''),
    ('''        opt = self.plan(hand, known, cands, dmg)''',
     '''        self._a = a if self.reveal >= 1 else None; self._hunter = hunter if self.reveal >= 2 else None      # M10 RD9: reveals bought with stars
        opt = self.plan(hand, known, cands, dmg)
        self._a = None; self._hunter = None'''),
    ('''        city_lost = (not breached) and self.infected > self.healthy()''',
     '''        city_lost = (not breached) and self.infected > self.healthy()
        if lever.get('city_lost_n'): city_lost = (not breached) and self.infected >= lever['city_lost_n']      # M10 RD4: a fixed INFECTED count; DOSEs do not count
        self.force_dmg = None; self.gain_step = None; rv = self.reveal; self.reveal = 0'''),
    ('''hand=hand, lines=[l.key() for l in lines], log=log)''', '''hand=hand, lines=[l.key() for l in lines], log=log, reveal=rv, dmg=dmg)'''),
])

# ------------------------------------------------------------------ campaign
patch('campaign.py', [
    ('''CHIP_F = {1: 0.90''', '''# M10 (all off = M9): STAR_P = per-challenge met rate (GDD 2.11 means of the 3 eligible challenges, okay / good); FLAW_Q = good play's extra chance a
# fight is flawless (<= 1 pip) given greedy's pool says not: (p_look - p_greedy) / (1 - p_greedy) at T1 (m1 vs fx / gap_ch pools); GAIN_CUTS = Heat gained
# since the last raid -> raid strength step 0..4; CORE_DMG = the Core retaliation raid's home hit; ELITE_SCH / K_SCH = Schematics per Elite / layer-4 Rack won
CFG.update(STAR_P={'okay': 0.36, 'good': 0.413}, FLAW_Q={'N': 0.069, 'N-': 0.031, 'E': 0.261, 'K': 0.261, 'R': 0.166}, GAIN_CUTS=(7, 13, 19, 26), CORE_DMG=36,
           ELITE_SCH=0, K_SCH=0, BOTH=False, SOCKET_CHIP=False)
CHIP_F = {1: 0.90'''),
    ('''            C.CHIP_P = self.chip_p; C.CHIP_F = self.chip_f[tier]; C.KCHIP_P = self.kchip_p; C.CHIPS0 = chips0 if self.capbase is None else 0; C.CAP = 99 if self.capbase is None else self.capbase + chips0; C.NCARD = ncard''',
     '''            C.CHIP_P = self.chip_p; C.CHIP_F = self.chip_f[tier]; C.KCHIP_P = self.kchip_p; C.CHIPS0 = chips0 if (self.capbase is None or CFG.get('SOCKET_CHIP')) else 0; C.CAP = 99 if self.capbase is None else self.capbase + chips0; C.NCARD = ncard
            C.BOTH = bool(CFG.get('BOTH'))      # M10'''),
    ('''                C.REWARD.clear(); C.REWARD.update(r0); C.CHIP_P = 0.0; C.CHIP_F = 1.0; C.KCHIP_P = 0.0; C.CHIPS0 = 0; C.CAP = 99; C.NCARD = 0''',
     '''                C.REWARD.clear(); C.REWARD.update(r0); C.CHIP_P = 0.0; C.CHIP_F = 1.0; C.KCHIP_P = 0.0; C.CHIPS0 = 0; C.CAP = 99; C.NCARD = 0; C.BOTH = False'''),
    ('''        self.picks = {'socket': 0, 'refit': 0, 'station': 0}; self.wpend = None; self.wound_down = 0; self.star_cards = 0; self.dealt = 0; self.gate_raids = 0; self.fr_built = 0; self.hh_route = 0''',
     '''        self.picks = {'socket': 0, 'refit': 0, 'station': 0}; self.wpend = None; self.wound_down = 0; self.star_cards = 0; self.dealt = 0; self.gate_raids = 0; self.fr_built = 0; self.hh_route = 0
        self.rev_bank = 0; self.core_pend = False; self.core_now = False      # M10
        self.m10 = dict(stars=0, reveals=0, rev_raids=0, rev2_raids=0, core_raids=0, core_loss=0, elite_sch=0, gain=[], dmg=[], clean_first=0, inf_close=[])'''),
    ('''            if win: self.outcome = 'WIN'; return None
            self.ops.remove(op); self.deaths += 1; gains.append(CFG['DEATH_BASE'] + 4)''',
     '''            if win: self.outcome = 'WIN'; return None
            self.ops.remove(op); self.deaths += 1; gains.append(CFG['DEATH_BASE'] + 4)
            if self.lever.get('core_retal'): self.core_pend = True      # M10 NR6: the Genome Core answers a failed breach with a raid at once'''),
    ('''        if rec['k_won']: self.schem += CFG['RACK_SCH'][tier]; self.inc['rack'] += CFG['RACK_SCH'][tier]
        cyc = sum(''', '''        if rec['k_won']: self.schem += CFG['RACK_SCH'][tier]; self.inc['rack'] += CFG['RACK_SCH'][tier]
        self.m10_run(rec, won)
        cyc = sum('''),
    ('''    def close(self, gains, sinks, retal, idle=False):
        self.closed += 1
        if self.closed % CFG['DOSE_EVERY'] == 0 and not idle: self.city.doses += 1
        why = self.hs.netrun(gains, sinks, retal)''',
     '''    def m10_run(self, rec, won):
        """M10: what a survived netrun's fights earn toward the next raid. RD9 stars / flawless fights buy reveals; CP7 a layer-4 Rack won adds one;
        HT5 / CP7 Elite and layer-4 Rack Schematics"""
        rv = self.lever.get('reveal'); g = self.mode == 'good'
        if rv:
            n = 0
            for f in won:
                if rv == 'star': n += sum(1 for _ in range(CFG['STAR_SLOTS']) if self.rng.random() < CFG['STAR_P']['good' if g else 'okay'])
                elif rv == 'flaw' or f[0] in ('E', 'K', 'F'):
                    n += 1 if (f[2] <= 1 or (g and self.rng.random() < CFG['FLAW_Q'][f[1]])) else 0
            self.m10['stars'] += n; self.rev_bank += n
        if self.lever.get('rack_reveal') and rec['k_won']: self.rev_bank += self.lever.get('reveal_price', 1)
        es = CFG['ELITE_SCH'] * sum(1 for f in won if f[0] == 'E') + (CFG['K_SCH'] if rec['k_won'] else 0)
        if es: self.schem += es; self.m10['elite_sch'] += es

    def close(self, gains, sinks, retal, idle=False):
        self.closed += 1
        if self.closed % CFG['DOSE_EVERY'] == 0 and not idle: self.city.doses += 1
        why = self.hs.netrun(gains, sinks, retal)
        if self.core_pend:          # M10 NR6
            self.core_pend = False; self.core_now = True; self.city.force_dmg = CFG['CORE_DMG']; self.m10['core_raids'] += 1; why = why or 'core'
            self.trig.setdefault('core', 0)'''),
    ('''        self.city.stations = 1 if self.station_op is not None else 0
        res = self.city.raid(self.rng, self.raids, self.hs.heat, self.lever); self.station_op_pre = self.station_op''',
     '''        self.city.stations = 1 if self.station_op is not None else 0
        if self.lever.get('raid_gain'): st_ = sum(1 for c in CFG['GAIN_CUTS'] if self.hs.gained >= c); self.city.gain_step = st_; self.m10['gain'].append(self.hs.gained)      # M10 HT5
        if self.lever.get('reveal') or self.lever.get('rack_reveal'):
            self.city.reveal = min(self.lever.get('reveal_cap', 2), self.rev_bank // self.lever.get('reveal_price', 1)); self.rev_bank = 0      # M10 RD9: spent (or lost) at this raid
            self.m10['reveals'] += self.city.reveal; self.m10['rev_raids'] += self.city.reveal >= 1; self.m10['rev2_raids'] += self.city.reveal >= 2
        res = self.city.raid(self.rng, self.raids, self.hs.heat, self.lever); self.station_op_pre = self.station_op
        if self.lever.get('raid_gain') or self.lever.get('core_retal'): self.m10['dmg'].append(res['dmg'])
        if self.lever.get('city_lost_n'): self.m10['inf_close'].append(self.city.infected)'''),
    ('''        if res['breached']: self.outcome = 'BREACHED'
        elif res['city_lost']: self.outcome = 'CITY LOST\'''',
     '''        if res['breached']: self.outcome = 'BREACHED'
        elif res['city_lost']: self.outcome = 'CITY LOST'
        if self.core_now:
            self.core_now = False
            if self.outcome in ('BREACHED', 'CITY LOST'): self.m10['core_loss'] = 1'''),
    ('''        pol = self.lever.get('rank_choice')
        if not pol or op.rank not in (2, 3): return
        if pol == 'role': order = ('station', 'refit', 'socket') if via == 'post' else ('refit', 'socket')''',
     '''        pol = self.lever.get('rank_choice')
        if not pol or op.rank not in (2, 3): return
        if pol == 'role2': order = ('station', 'refit', 'socket') if via == 'post' else (('socket', 'refit') if op.rank == 2 else ('refit', 'socket'))      # M10 HQ4
        elif pol == 'role': order = ('station', 'refit', 'socket') if via == 'post' else ('refit', 'socket')'''),
    ('''        self.city.station_card = ('D', 'GUARD2') if self.station_op.g2 else RD.STATION_CARD; self.city.post = self.station_site''',
     '''        self.city.station_card = ('D', 'GUARD2') if self.station_op.g2 else RD.STATION_CARD; self.city.post = self.station_site
        if self.lever.get('safe_wild'): self.city.station_card = ('*', self.city.station_card[1])      # M10 RD8: the Safehouse's station card answers any type'''),
    ('''        c = self.city
        d = min(CFG['HOME_MAX'] - c.home, self.schem); c.home += d; self.schem -= d; self.spent['home'] += d''',
     '''        c = self.city
        n = self.lever.get('city_lost_n')
        if n and self.lever.get('clean_first'):          # M10 RD4: an okay player CLEANs first while one more lost Site would end the campaign
            while c.infected >= n - 1 and self.schem >= CFG['CLEAN']: self.schem -= CFG['CLEAN']; c.infected -= 1; self.spent['clean'] += CFG['CLEAN']; self.m10['clean_first'] += 1
        d = min(CFG['HOME_MAX'] - c.home, self.schem); c.home += d; self.schem -= d; self.spent['home'] += d'''),
    ('''                    picks=dict(self.picks), wound_down=self.wound_down, star_cards=self.star_cards, dealt=self.dealt, gate_raids=self.gate_raids, fr_built=self.fr_built, nfr=len(self.city.fr), dose_end=self.city.doses)''',
     '''                    picks=dict(self.picks), wound_down=self.wound_down, star_cards=self.star_cards, dealt=self.dealt, gate_raids=self.gate_raids, fr_built=self.fr_built, nfr=len(self.city.fr), dose_end=self.city.doses,
                    m10=self.m10)'''),
])
print('patched')
