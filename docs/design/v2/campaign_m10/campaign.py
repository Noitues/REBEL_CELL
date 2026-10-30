"""M3 task 1: one campaign sim. Netruns drawn by Site tier (T1 starting deck m1; T2 / T3 typical veteran v2t2 / sv3B, the provisional T3
lever) through the M1/M2 jack-out composer (okay greedy fights, route mode careful / plan (okay) / hungry); raids played through a small v2 Tide
model (raid.py) by a greedy defender; roster, Heat (m2_heat.HeatState, R 13, Elite +2), INFECTED / DOSE / CLEAN, assets, Schematics.
python campaign.py run NCAMP [LEVER] -> camp_<lever>.json ; python campaign.py selftest"""
import sys
sys.dont_write_bytecode = True
import json, random, statistics as stt, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import m2_core as M, m1_core as C
import m2_heat as H
import raid as RD

CFG = dict(R=13, BACKSTOP=5, ELITE_H=2, EXPLOIT_H=5, DEATH_BASE=10, RACK_H={1: 2, 2: 3, 3: 5, 4: 8},
           RACK_SCH={1: 10, 2: 17, 3: 29, 4: 50}, CYC_FIGHT=20, CYC_ELITE=35, CYC_KEEP=0.5, CYC_PER_SCH=10, ASSET_P=0.4,
           COOL_AT=75, COOL_BASE=25, COOL_STEP=5, COOL_AMT=7, SAFEHOUSE=20, START_SCH=20, ROOKIE=15, MAX_ROSTER=2, HOME_MAX=50, DOSE_EVERY=4, CLEAN=10, REPAIR=15, RUNHP={1: 30, 2: 31, 3: 32, 4: 33},
           STAR_SLOTS=3, STAR_TYPES=6, P_MET=0.10, BUG_RATIO={1: (1.0, 1.29, 1.32), 2: (1.0, 1.29, 1.32), 3: (1.0, 1.13, 1.33)},
           BREACH_P={0: 0.70, 1: 0.60, 2: 0.50}, PLAN=(5, 5, 3), BREACH_RANK=3, MAX_RUNS=80, NBANK=600,
           JACK=(9, 9), REFIT_F=0.89, GOOD_F={'N': 0.909, 'N-': 0.915, 'E': 0.825, 'K': 0.825, 'R': 0.740}, FR_T1_COST=10, STAR_W=(2, 2, 4), POOL_MULT=None)
# M9: JACK = (layer-4 Rack, layer-6) jack-out thresholds (0 = no exit there); REFIT_F = a SHIELD -> BULWARK refit's factor on later fights' HP loss
# (B1: both SHIELDs +1 block = x0.78 over FREE SOAK alone at T3, so x0.89 per slice); GOOD_F = lookahead-2 / greedy loss per node on paired seeds
# (a1 pools, M7 Trigger rule, T1: N 24, E 20, R 20 seeds; N- from fx/m1, 80 seeds), applied at every tier (an assumption: no paired look pools at T2+);
# FR_T1_COST = the extra cost of a Firewall Relay (30) over a Relay (20); STAR_W = star reward weights (DOSE, defense card, the 4 others) in the hard-play challenges
# M10 (all off = M9): STAR_P = per-challenge met rate (GDD 2.11 means of the 3 eligible challenges, okay / good); FLAW_Q = good play's extra chance a
# fight is flawless (<= 1 pip) given greedy's pool says not: (p_look - p_greedy) / (1 - p_greedy) at T1 (m1 vs fx / gap_ch pools); GAIN_CUTS = Heat gained
# since the last raid -> raid strength step 0..4; CORE_DMG = the Core retaliation raid's home hit; ELITE_SCH / K_SCH = Schematics per Elite / layer-4 Rack won
CFG.update(STAR_P={'okay': 0.36, 'good': 0.413}, FLAW_Q={'N': 0.069, 'N-': 0.031, 'E': 0.261, 'K': 0.261, 'R': 0.166}, GAIN_CUTS=(7, 13, 19, 26), CORE_DMG=36,
           ELITE_SCH=0, K_SCH=0, BOTH=False, SOCKET_CHIP=False)
CHIP_F = {1: 0.90, 2: 0.88, 3: 0.83, 4: 0.64}      # M5: per extra +1 shot chip, factor on later fights' HP loss (GDD 6.1: x0.83 at T3, x0.64 at T4; T1 / T2 interpolated, an assumption)
MODE_REWARD = {'careful': dict(E=-1.0, K=-1.0), 'plan': {}, 'hungry': dict(E=5.0, K=6.0), 'good': {}}
TAGS = {1: 'm1', 2: 'v2t2', 3: 'sv3B'}           # T1 start deck, T2 / T3 typical veteran (B1 build, provisional T3 lever)
BUGTAG1 = {0: 'm1', 1: 'gb1t1', 2: 'gb2t1'}      # T1 has measured Bug pools; T2 / T3 scale their pools by the measured Bug ratio
# M7 (d): the new Trigger rule (ring +1 while the Adjuster is on the board) pools; N- (no Adjuster) is unchanged by the rule and keeps the old pool
M7SPEC = {(1, 0): ('a1', 'm1'), (1, 1): ('agb1t1', 'gb1t1'), (1, 2): ('agb2t1', 'gb2t1'), (2, 0): ('av2t2', 'v2t2'), (3, 0): ('asv3B', 'sv3B'),
          (3, 1): ('asv3B_b1', 'asv3B_b1'), (3, 2): ('asv3B_b2', 'asv3B_b2')}
if os.environ.get('M8_T3') == 'h12':      # M8 (d): Adjuster HP 12 at T3 (pools h12t3*; N- has no Adjuster and keeps the old pool)
    M7SPEC.update({(3, 0): ('h12t3', 'sv3B'), (3, 1): ('h12t3_b1', 'asv3B_b1'), (3, 2): ('h12t3_b2', 'asv3B_b2')})
DGUARD = ('D', 'GUARD')


def m7spec(tier, bug):
    a, n = M7SPEC[(tier, bug)]
    return {'N': a, 'N-': n, 'E': a, 'K': a + ':E', 'R': a}


class Bank:
    def __init__(self, n, chip_p=0.0, chip_f=None, kchip_p=0.0, m7=False, capbase=None, good=False):
        self.good = good; self.capbase = capbase; self.n = n; self.cache = {}; self.pl = {}; self.chip_p = chip_p; self.chip_f = chip_f or CHIP_F; self.kchip_p = kchip_p; self.m7 = m7

    def pools(self, tier, bug):
        k = (tier, bug)
        if k not in self.pl:
            if self.m7 and (tier, bug) in M7SPEC: self.pl[k] = C.pools_for('greedy', m7spec(tier, bug), M.ALL)
            elif self.m7:
                base = C.pools_for('greedy', m7spec(tier, 0), M.ALL); f = CFG['BUG_RATIO'][tier][bug]
                self.pl[k] = {sn: [x * f for x in v] for sn, v in base.items()}
            elif tier == 1: self.pl[k] = C.pools_for('greedy', M.spec_for(BUGTAG1[bug]), M.ALL)
            else:
                base = C.pools_for('greedy', M.spec_for(TAGS[tier]), M.ALL); f = CFG['BUG_RATIO'][tier][bug]
                self.pl[k] = {sn: [x * f for x in v] for sn, v in base.items()}
        return self.pl[k]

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
        k = (tier, reg, xe, bug, mode, chips0, ncard, refits)
        if k not in self.cache:
            adj_p = (1 / 3, 2 / 3, 1.0)[reg]
            r0 = dict(C.REWARD); C.REWARD.update(MODE_REWARD[mode])    # careful / hungry = the okay HP-safe planner with Elite / layer-4 Rack values changed
            C.CHIP_P = self.chip_p; C.CHIP_F = self.chip_f[tier]; C.KCHIP_P = self.kchip_p; C.CHIPS0 = chips0 if (self.capbase is None or CFG.get('SOCKET_CHIP')) else 0; C.CAP = 99 if self.capbase is None else self.capbase + chips0; C.NCARD = ncard
            C.BOTH = bool(CFG.get('BOTH'))      # M10
            try:
                self.cache[k] = M.runs2('greedy', self.scaled(tier, bug, refits), tuple(CFG['JACK']), self.n, 1 + 10000 * xe + 3000 * reg + 100000 * tier + 7 * bug, adj_p,
                                        25.0 * xe, 'plan', CFG['RUNHP'][tier])
            finally:
                C.REWARD.clear(); C.REWARD.update(r0); C.CHIP_P = 0.0; C.CHIP_F = 1.0; C.KCHIP_P = 0.0; C.CHIPS0 = 0; C.CAP = 99; C.NCARD = 0; C.BOTH = False
        return self.cache[k]

    def draw(self, rng, tier, heat, xe, bug, mode, chips0=0, ncard=0, refits=0): return rng.choice(self.cell(tier, heat, min(2, xe), min(2, bug), mode, chips0, ncard, refits))


class Op:
    def __init__(self, i): self.id = i; self.rank = 0; self.wounded = False; self.post = None; self.sockets = 0; self.refits = 0; self.g2 = False


def plan_targets():
    """claim order by tier (ties by Site id): T1 spoke Sites and T1 objectives, T2 (the 3 Exploits first), T3"""
    t = RD.TIER
    t1 = sorted(s for s in RD.SITES if t[s] == 1); t2 = sorted(s for s in RD.SITES if t[s] == 2)
    t2 = [s for s in RD.EXPLOITS] + [s for s in t2 if s not in RD.EXPLOITS]; t3 = sorted(s for s in RD.SITES if t[s] == 3)
    return {1: t1, 2: t2, 3: t3}


def claimable(owned, s):
    if owned.get(s) in ('OK', 'DOWN'): return False
    return any(n == 'home' or owned.get(n) in ('OK', 'DOWN') for n in RD.ADJ[s])


class Camp:
    def __init__(self, seed, mode, bank, lever=None, breach_p=None):
        self.rng = random.Random(seed); self.seed = seed; self.mode = mode; self.bank = bank; self.lever = lever or {}
        self.hs = H.HeatState(CFG['R'], CFG['BACKSTOP']); self.ops = [Op(0), Op(1)]; self.nid = 2
        self.city = RD.City(self.lever); self.schem = CFG['START_SCH']; self.exploits = set(); self.claimed = {1: 0, 2: 0, 3: 0}
        self.runs = 0; self.closed = 0; self.deaths = 0; self.raids = 0; self.extra = 0; self.minor_seen = set(); self.inf_log = []; self.heat_log = []
        self.outcome = None; self.breach_tries = 0; self.retake = set(); self.breach_p = breach_p or CFG['BREACH_P']; self.raid_log = []
        self.inc = {'rack': 0, 'cyc': 0, 'clean': 0}; self.spent = {'home': 0, 'repair': 0, 'clean': 0, 'recruit': 0}; self.jacks = 0; self.reclaims = 0; self.reclaimed = False; self.trig = {k: 0 for k in H.TRIG}; self.stars_dose = 0; self.ghosts = 0; self.home_hits = 0
        self.cleans = 0; self.rank_station = 0; self.station_op = None; self.station_site = None; self.cool_n = 0; self.cool_spent = 0; self.idles = 0; self.recalls = 0; self.stationings = 0
        self.rank3_at = None; self.breach_rank = None; self.safehouse = False; self.wounds = 0; self.cools = 0; self.clean_sch = 0; self.sat_out = []; self.chips = 0
        self.pend = None; self.station_op_pre = None; self.ndn_hist = [0] * 5; self.hit_hist = [0] * 5; self.kchips = 0; self.repairs = 0; self.sites_lost = 0; self.fell = 0; self.tight = 0; self.rank_wait = 0; self.first_clean = None
        self.ncards = 0; self.rank_low = 0; self.bugsum = 0; self.nbugrun = 0
        self.picks = {'socket': 0, 'refit': 0, 'station': 0}; self.wpend = None; self.wound_down = 0; self.star_cards = 0; self.dealt = 0; self.gate_raids = 0; self.fr_built = 0; self.hh_route = 0
        self.rev_bank = 0; self.core_pend = False; self.core_now = False      # M10
        self.m10 = dict(stars=0, reveals=0, rev_raids=0, rev2_raids=0, core_raids=0, core_loss=0, elite_sch=0, gain=[], dmg=[], clean_first=0, inf_close=[])

    # ---------------------------------------------------------------- roster
    def alive(self): return [o for o in self.ops]

    def avail(self): return [o for o in self.ops if not o.wounded and o is not self.station_op]

    def recruit(self):
        while len(self.ops) < CFG['MAX_ROSTER']:
            if not self.ops: self.ops.append(Op(self.nid)); self.nid += 1; continue
            if self.schem >= CFG['ROOKIE']: self.schem -= CFG['ROOKIE']; self.spent['recruit'] += CFG['ROOKIE']; self.ops.append(Op(self.nid)); self.nid += 1
            else: break

    def pick_op(self, tier):
        ok = [o for o in self.avail() if o.rank >= tier - 1]
        return min(ok, key=lambda o: (o.rank, o.id)) if ok else None

    # ---------------------------------------------------------------- what to run next
    def next_job(self):
        top = max([o.rank for o in self.avail()] or [-1])
        if top < CFG['BREACH_RANK'] and len(self.exploits) == 3 and all(self.claimed[t] >= CFG['PLAN'][t - 1] for t in (1, 2, 3)): self.rank_wait += 1      # M6: the breach waits on Rank
        if not self.avail() and self.station_op is not None: self.recall()
        if not self.avail(): return ('idle', 1, None)
        if top >= CFG['BREACH_RANK'] and len(self.exploits) == 3 and (all(self.claimed[t] >= CFG['PLAN'][t - 1] for t in (1, 2, 3)) or self.runs >= CFG['MAX_RUNS'] - 8):
            if not self.lever.get('breach_t3') or any(RD.TIER[s] == 3 and v in ('OK', 'DOWN') for s, v in self.city.owned.items()): return ('breach', 4, None)
            # M5: the breach launches from an owned T3 Site: a TAKEN one is reclaimed, else a free claimable one is run
            j = self.reach_t3()
            if j: return j
        if self.lever.get('smart_reclaim', True) and top >= 1 and len(self.exploits) < 3:
            # M4 rule of play: an Exploit Site that is not claimable because its chain is TAKEN is reached by reclaiming the TAKEN Site that blocks it (a reclaim is one fight)
            for x in RD.EXPLOITS:
                if x in self.exploits or claimable(self.city.owned, x) or self.city.owned.get(x) in ('OK', 'DOWN'): continue
                for n in sorted(RD.ADJ[x] | {x}):
                    if self.city.owned.get(n) == 'TAKEN' and claimable(self.city.owned, n): return ('reclaim', RD.TIER[n], n)
        mt = self.lever.get('reclaim_min_tier', 1)
        taken = sorted(s for s, v in self.city.owned.items() if v == 'TAKEN' and RD.TIER[s] >= mt and claimable({k: v for k, v in self.city.owned.items()}, s))
        chain = set()
        for x in RD.EXPLOITS:
            if x not in self.exploits: chain |= RD.ADJ[x] | {x}
        taken.sort(key=lambda t: (t not in chain, t))
        if taken and self.lever.get('reclaim', True) and not self.reclaimed and self.reclaims < self.lever.get('reclaim_max', 999): self.reclaimed = True; return ('reclaim', RD.TIER[taken[0]], taken[0])
        for s in sorted(self.retake):
            if (claimable(self.city.owned, s) or self.city.owned.get(s) in ('OK', 'DOWN')) and top >= 1: return ('netrun', 2, s)
        if len(self.exploits) < 3 and top >= 1:          # the breach needs all 3 Exploits: an unheld, claimable Exploit Site comes first
            for s in RD.EXPLOITS:
                if s not in self.exploits and (claimable(self.city.owned, s) or self.city.owned.get(s) in ('OK', 'DOWN')): return ('netrun', 2, s)     # M4: or a held Site whose Exploit is gone (re-take run)
        tg = plan_targets()
        for t in (1, 2, 3):
            if self.claimed[t] >= CFG['PLAN'][t - 1]: continue
            if top < t - 1: break
            for s in tg[t]:
                if s not in self.city.owned and claimable(self.city.owned, s): return ('netrun', t, s)
        # plan done or blocked: the highest tier the roster can run, on any claimable unowned Site, else a patrol at that tier
        for t in (3, 2, 1):
            if top < t - 1: continue
            for s in plan_targets()[t]:
                if s not in self.city.owned and claimable(self.city.owned, s): return ('netrun', t, s)
        if self.lever.get('breach_t3'):          # M5: the plan is blocked by TAKEN Sites on the way to a T3 Site: reclaim toward it, then any TAKEN Site
            j = self.reach_t3()
            if j and top >= RD.TIER[j[2]] - 1: return j
            for s in sorted(s for s, v in self.city.owned.items() if v == 'TAKEN' and claimable(self.city.owned, s) and top >= RD.TIER[s] - 1): return ('reclaim', RD.TIER[s], s)
        if self.lever.get('no_patrol'): return ('idle', 1, None)        # M5: patrols are cut; nothing to run = wait at HQ (a stall, counted)
        return ('patrol', max(1, min(3, top + 1)), None)

    # ---------------------------------------------------------------- one netrun closes
    def netrun(self, kind, tier, site):
        self.sat_out = [o for o in self.ops if o.wounded]          # M5: a wounded operative sits out this netrun and is fit again after it
        r = self._netrun(kind, tier, site)
        for o in self.sat_out: o.wounded = False
        return r

    def _netrun(self, kind, tier, site):
        self.runs += 1; gains = []; sinks = 0; retal = False; bug = min(2, self.city.infected)
        if kind == 'idle': self.idles += 1; return self.close([], 0, False, True)
        if kind != 'breach': self.bugsum += bug; self.nbugrun += 1
        if kind == 'breach':
            op = max((o for o in self.avail() if o.rank >= CFG['BREACH_RANK']), key=lambda o: (o.rank, -o.id))
            self.breach_tries += 1
            if self.breach_rank is None: self.breach_rank = op.rank
            win = self.rng.random() < self.breach_p[min(2, self.city.infected)]
            if win: self.outcome = 'WIN'; return None
            self.ops.remove(op); self.deaths += 1; gains.append(CFG['DEATH_BASE'] + 4)
            cr = self.lever.get('core_retal')       # M10 NR6: the Genome Core answers a failed breach with a raid at once ('retry': only the failed retry, which also spends the Exploits)
            if cr and (cr != 'retry' or self.breach_tries >= 2): self.core_pend = True
            if self.breach_tries >= 2:
                self.retake = set(self.exploits); self.exploits = set(); self.breach_tries = 0
            return self.close(gains, 0, False)
        op = self.pick_op(tier)
        if op is None: tier = 1; op = self.pick_op(1)
        if op is None: self.idles += 1; return self.close([], 0, False, True)
        if kind == 'reclaim':
            pl = self.bank.pools(tier, bug); lost = self.rng.choice(pl['N-'])
            self.reclaims += 1
            if lost < CFG['RUNHP'][tier]: self.city.reclaim(site)
            if not self.lever.get('rc_cadence', True): return None      # M4 rule: a reclaim does not tick the raid cadence (Heat backstop, DOSE counter)
            return self.close([], 0, False)
        chips0 = min(2, max(0, op.rank - 1)) if self.lever.get('rank_sockets') else 0       # M7 (c): Rank 2 / 3 each open a Firmware socket = +1 shot chip
        if self.lever.get('rank_choice'): chips0 = op.sockets            # M9 (3): only the sockets chosen
        ncard = self.ncard_for()
        rec = self.bank.draw(self.rng, tier, self.hs.heat, self.extra, bug, self.mode, chips0, ncard, op.refits); self.extra = 0
        for _ in range(rec.get('cards', 0)):
            ck = self.card_kind(); self.city.camp_cards.append(ck); self.ncards += 1
            if self.lever.get('deal_next'): self.city.next_hand.append(ck); self.dealt += 1     # M9 (2): dealt into the next raid hand
        gains.append(rec['elites'] * CFG['ELITE_H']); self.chips += rec.get('chips', 0); self.kchips += rec.get('kchips', 0)
        fights = [f for f in rec['fights']]; won = [f for f in fights if f[2] < f[3]]
        if rec['died']:
            self.ops.remove(op); self.deaths += 1; gains.append(CFG['DEATH_BASE'] + tier)
            if rec['k_won']: self.schem += CFG['RACK_SCH'][tier]; self.inc['rack'] += CFG['RACK_SCH'][tier]
            return self.close(gains, 0, False)
        if rec['k_won']: self.schem += CFG['RACK_SCH'][tier]; self.inc['rack'] += CFG['RACK_SCH'][tier]
        self.m10_run(rec, won)
        cyc = sum((CFG['CYC_ELITE'] if f[0] in ('E', 'K', 'F') else CFG['CYC_FIGHT']) for f in won) * 1.7 ** (tier - 1)
        self.schem += int(cyc * CFG['CYC_KEEP'] / CFG['CYC_PER_SCH']); self.inc['cyc'] += int(cyc * CFG['CYC_KEEP'] / CFG['CYC_PER_SCH'])
        nass = sum(1 for _ in won if self.rng.random() < CFG['ASSET_P'])
        for _ in range(nass): self.city.add_asset(self.rng)
        if not self.lever.get('star_w'): nd = sum(1 for _ in won for _s in range(CFG['STAR_SLOTS']) if self.rng.random() < CFG['P_MET'] / CFG['STAR_TYPES'])
        else:      # M9 (2): the two hard-play challenges (Trigger hits, Adjuster damage; half the draws) pay DOSE / defense card / other by STAR_W
            nd = 0; wd, wc, wo = CFG['STAR_W']; pm = self.lever.get('p_met', CFG['P_MET'])
            for _ in won:
                for _s in range(CFG['STAR_SLOTS']):
                    if self.rng.random() >= pm: continue
                    hard = self.rng.random() < 0.5; x = self.rng.random()
                    if not hard: nd += x < 1 / CFG['STAR_TYPES']; continue
                    x *= (wd + wc + wo)
                    if x < wd: nd += 1
                    elif x < wd + wc: self.city.camp_cards.append(self.card_kind()); self.star_cards += 1
        self.stars_dose += nd; self.city.doses += nd
        if rec['extracted']: self.jacks += 1; return self.close(gains, 0, False)
        # completed
        if not self.lever.get('rank_top') or tier >= op.rank + 1: self.rank_up(op, 'run')       # M7 (c): Rank counts only a clear at the operative's highest open tier (Rank r opens T(r+1))
        else: self.rank_low += 1
        if op.rank >= 3 and self.rank3_at is None: self.rank3_at = self.runs
        if kind == 'netrun':
            gains.append(CFG['RACK_H'][tier]); self.schem += CFG['RACK_SCH'][tier]; self.inc['rack'] += CFG['RACK_SCH'][tier]
            self.city.claim(site); self.claimed[tier] += 1
            if RD.TIER[site] == 1 and self.lever.get('fr_t1') and self.schem >= CFG['FR_T1_COST']:       # M9 (5): build a Firewall Relay on T1 Sites
                self.schem -= CFG['FR_T1_COST']; self.city.fr[site] = RD.City.fr_type(site); self.fr_built += 1
            if RD.TIER[site] == 1 and self.lever.get('proxy') and not self.city.proxy: self.city.proxy.add(site)       # M9 (5): one Proxy Relay (profile unlock)
            if site in RD.EXPLOITS:
                gains.append(CFG['EXPLOIT_H']); retal = self.hs.heat >= 50; self.exploits.add(site); self.retake.discard(site)
            sinks += -RD.OBJ_HEAT.get(site, 0)
        return self.close(gains, sinks, retal)

    def m10_run(self, rec, won):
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
            self.trig.setdefault('core', 0)
        for L in H.MINOR_ELITE:
            if self.hs.heat >= L and L not in self.minor_seen: self.minor_seen.add(L); self.extra += 1
        if why:
            self.trig[why] += 1; self.raid()
        self.hq()
        self.recruit()
        self.station()
        self.inf_log.append(self.city.infected); self.heat_log.append(self.hs.heat)
        return why

    def raid(self):
        self.raids += 1; self.reclaimed = False; self.pend = None
        self.city.stations = 1 if self.station_op is not None else 0
        if self.lever.get('raid_gain'): st_ = sum(1 for c in CFG['GAIN_CUTS'] if self.hs.gained >= c); self.city.gain_step = st_; self.m10['gain'].append(self.hs.gained)      # M10 HT5
        if self.lever.get('reveal') or self.lever.get('rack_reveal'):
            self.city.reveal = min(self.lever.get('reveal_cap', 2), self.rev_bank // self.lever.get('reveal_price', 1)); self.rev_bank = 0      # M10 RD9: spent (or lost) at this raid
            self.m10['reveals'] += self.city.reveal; self.m10['rev_raids'] += self.city.reveal >= 1; self.m10['rev2_raids'] += self.city.reveal >= 2
        res = self.city.raid(self.rng, self.raids, self.hs.heat, self.lever); self.station_op_pre = self.station_op
        if self.lever.get('raid_gain') or self.lever.get('core_retal'): self.m10['dmg'].append(res['dmg'])
        if self.lever.get('city_lost_n'): self.m10['inf_close'].append(self.city.infected)
        if self.wpend:          # M9 (3) 'fall': last raid's post Site was left DOWN and fell at this raid's start
            o, st_ = self.wpend; self.wpend = None
            if st_ in res.get('fell', ()) and o in self.ops: o.wounded = True; self.wounds += 1
        if res.get('gates'): self.gate_raids += 1
        self.hh_route += res.get('routes', 0)
        if res['clean']: self.cleans += 1; self.clean_sch += res['clean_sch']
        self.sites_lost += len(res['taken']); self.fell += len(res.get('fell', ())); self.tight += 1 if res.get('tight') else 0
        self.ndn_hist[min(4, len(res.get('down', [])))] += 1; self.hit_hist[min(4, len(res.get('down', [])) + len(res.get('nt', res['taken'])))] += 1
        if self.station_op is not None:
            if res['clean']:
                self.rank_up(self.station_op, 'post'); self.rank_station += 1
                if self.station_op.rank >= 3 and self.rank3_at is None: self.rank3_at = self.runs
            w = self.lever.get('wound')
            if self.station_site in res['taken'] or (w == 'down' and self.station_site in res.get('down', ())): self.station_op.wounded = True; self.wounds += 1
            if self.station_site in res.get('down', ()): self.wound_down += 1
            if w == 'fall' and self.station_site in res.get('down', ()): self.wpend = (self.station_op, self.station_site)     # M9 (3): wounded if the Site falls
            self.release()
        if self.lever.get('clean_rule') == 'mended' and not res['clean'] and not res.get('nt', res['taken']) and res.get('down', []): self.pend = dict(sites=list(res.get('down', [])), val=res.get('clean_val', res['clean_sch']), op=self.station_op_pre)
        self.raid_log.append(res['tier'])
        self.ghosts += res['ghost']; self.home_hits += res['home_hits']
        dh = res['heat']
        if res['clean']: dh -= 5; self.schem += res['clean_sch']; self.inc['clean'] += res['clean_sch']
        self.hs.raid(dh)
        if res['breached']: self.outcome = 'BREACHED'
        elif res['city_lost']: self.outcome = 'CITY LOST'
        if self.core_now:
            self.core_now = False
            if self.outcome in ('BREACHED', 'CITY LOST'): self.m10['core_loss'] = 1

    def rank_up(self, op, via):
        """M9 (3): Rank 2 and Rank 3 each give one choice (lever rank_choice = policy): +1 Firmware socket (capacity), a SHIELD -> BULWARK refit
        (at most 2: the Breaker has 2 SHIELDs) or the upgraded station card (a D GUARD that shields its Site for 2 beams; once).
        Policies: 'socket' (= M8), 'refit', 'station' (each falls back to a socket), 'role' (on post: station card, else refit; running: refit, else socket)."""
        op.rank += 1
        pol = self.lever.get('rank_choice')
        if not pol or op.rank not in (2, 3): return
        if pol == 'role2': order = ('station', 'refit', 'socket') if via == 'post' else (('socket', 'refit') if op.rank == 2 else ('refit', 'socket'))      # M10 HQ4
        elif pol == 'role': order = ('station', 'refit', 'socket') if via == 'post' else ('refit', 'socket')
        else: order = (pol, 'socket')
        for c in order:
            if c == 'refit' and op.refits >= 2: continue
            if c == 'station' and op.g2: continue
            if c == 'socket': op.sockets += 1
            elif c == 'refit': op.refits += 1
            else: op.g2 = True
            self.picks[c] += 1; return

    def reach_t3(self):
        """M5: the nearest not-live step on the shortest chain home -> ... -> a T3 Site (fewest non-live Sites, ties by Site id): a TAKEN one is reclaimed, a free one is run"""
        own = self.city.owned; live = lambda s: own.get(s) in ('OK', 'DOWN'); best = None
        for t in sorted(s for s in RD.SITES if RD.TIER[s] == 3):
            path = []; x = t                     # chain down the spoke: t3 <- t2 <- t1 (the LINKS tree), objectives hang off T1 / T2
            seen = {t}; stack = [[t]]; found = None
            while stack and found is None:
                p = stack.pop(0)
                for n in sorted(RD.ADJ[p[-1]]):
                    if n == 'home': found = p[::-1]; break
                    if n == 'core' or n in seen: continue
                    seen.add(n); stack.append(p + [n])
            if not found: continue
            nl = [s for s in found if not live(s)]
            key = (len(nl), t)
            if best is None or key < best[0]: best = (key, nl)
        if not best or not best[1]: return None
        s = best[1][0]
        return ('reclaim' if own.get(s) == 'TAKEN' else 'netrun', RD.TIER[s], s)

    def ncard_for(self):
        """M7 (a): how many of this run's chip offers (Elite / layer-4 Rack wins) the player takes as a typed defense card.
        'chip' = never; 'card' = always; 'mix' = a card while the standing defense deck holds fewer than 3 D GUARDs (the one GUARD the offer has)"""
        p = self.lever.get('pick', 'chip')
        if p == 'card': return 9
        if p == 'mix': return max(0, self.lever.get('mix_n', 3) - self.city.count(DGUARD))
        return 0

    def card_kind(self):
        """the typed card taken: lever card_kind 'D' / 'N' / 'E', or 'auto' = D GUARD below 3, else the rarer of N JAM / E SHIFT (ties JAM)"""
        k = self.lever.get('card_kind', 'auto'); c = self.city
        if k == 'D': return DGUARD
        if k == 'N': return ('N', 'JAM')
        if k == 'E': return ('E', 'SHIFT')
        if c.count(DGUARD) < 3: return DGUARD
        return ('N', 'JAM') if c.count(('N', 'JAM')) <= c.count(('E', 'SHIFT')) else ('E', 'SHIFT')

    def release(self):
        self.station_op = None; self.station_site = None; self.city.stations = 0; self.city.post = None

    def recall(self):
        self.recalls += 1; self.release()

    def station(self):
        """M5 policy: with a roster of 2+ (and a spare runner left), post the lowest-Rank operative on the live Site of the spoke with the fewest owned Sites"""
        if not self.lever.get('station') or self.station_op is not None: return
        av = self.avail()
        if len(self.ops) < 2 or len(av) < 2: return
        live = self.city.live()
        if not live: return
        if not self.safehouse:
            if self.schem < CFG['SAFEHOUSE']: return
            self.schem -= CFG['SAFEHOUSE']; self.safehouse = True; self.spent['recruit'] += CFG['SAFEHOUSE']
        cnt = {x: sum(1 for s in live if RD.SPOKE[s] == x) for x in RD.SPOKES}
        self.station_site = min(live, key=lambda s: (cnt[RD.SPOKE[s]], RD.TIER[s], s))
        self.station_op = min(av, key=lambda o: (o.rank, o.id)); self.stationings += 1
        self.city.station_card = ('D', 'GUARD2') if self.station_op.g2 else RD.STATION_CARD; self.city.post = self.station_site
        if self.lever.get('safe_wild'): self.city.station_card = ('*', self.city.station_card[1])      # M10 RD8: the Safehouse's station card answers any type

    def hq(self):
        """HQ step (okay player): patch home to full first (home is the loss), then repair sentried DOWN Sites, then CLEAN"""
        c = self.city
        n = self.lever.get('city_lost_n')
        if n and self.lever.get('clean_first'):          # M10 RD4: an okay player CLEANs first while one more lost Site would end the campaign
            while c.infected >= n - 1 and self.schem >= CFG['CLEAN']: self.schem -= CFG['CLEAN']; c.infected -= 1; self.spent['clean'] += CFG['CLEAN']; self.m10['clean_first'] += 1
        d = min(CFG['HOME_MAX'] - c.home, self.schem); c.home += d; self.schem -= d; self.spent['home'] += d
        for s in sorted(s for s, v in c.owned.items() if v == 'DOWN'):
            if self.schem >= CFG['REPAIR']: self.schem -= CFG['REPAIR']; c.owned[s] = 'OK'; self.spent['repair'] += CFG['REPAIR']; self.repairs += 1
        if self.pend and all(c.owned.get(s) == 'OK' for s in self.pend['sites']):          # M6 'mended' clean: every Site the raid set DOWN is back before the next raid
            p = self.pend; self.pend = None; self.cleans += 1; self.clean_sch += p['val']; self.schem += p['val']; self.inc['clean'] += p['val']; self.hs._set(self.hs.heat - 5, False)
            if p['op'] is not None and p['op'] in self.ops:
                self.rank_up(p['op'], 'post'); self.rank_station += 1
                if p['op'].rank >= 3 and self.rank3_at is None: self.rank3_at = self.runs
        while c.infected > 0 and self.schem >= CFG['CLEAN']: self.schem -= CFG['CLEAN']; c.infected -= 1; self.spent['clean'] += CFG['CLEAN']
        if self.lever.get('cool'):          # M5: COOL (-7 Heat for 25 + 5 per earlier purchase) while Heat >= 75 and the Schematics allow
            while self.hs.heat >= CFG['COOL_AT']:
                cost = CFG['COOL_BASE'] + CFG['COOL_STEP'] * self.cool_n
                if self.schem < cost + self.lever.get('cool_reserve', 0): break
                self.schem -= cost; self.cool_n += 1; self.cool_spent += cost; self.hs._set(self.hs.heat - CFG['COOL_AMT'], False)

    def play(self):
        while self.outcome is None and self.runs < CFG['MAX_RUNS']:
            kind, tier, site = self.next_job()
            self.netrun(kind, tier, site)
        if self.outcome is None: self.outcome = 'TIMEOUT'
        return dict(inc=self.inc, spent=self.spent, schem_end=self.schem, outcome=self.outcome, runs=self.runs, raids=self.raids, deaths=self.deaths, jacks=self.jacks, reclaims=self.reclaims, heat=self.hs.heat,
                    inf=self.inf_log, heat_log=self.heat_log, trig=self.trig, tiers=self.raid_log, stars_dose=self.stars_dose, ghosts=self.ghosts,
                    home_hits=self.home_hits, cleans=self.cleans, clean_sch=self.clean_sch, rank_station=self.rank_station, rank3_at=self.rank3_at, breach_rank=self.breach_rank, idles=self.idles, recalls=self.recalls, stationings=self.stationings, wounds=self.wounds, cool_n=self.cool_n, chips=self.chips, kchips=self.kchips, repairs=self.repairs, sites_lost=self.sites_lost, fell=self.fell, tight=self.tight, rank_wait=self.rank_wait, spent_cool=self.cool_spent, hit_hist=self.hit_hist, peak_inf=max(self.inf_log or [0]), owned=sum(1 for v in self.city.owned.values() if v != 'TAKEN'), ncards=self.ncards, rank_low=self.rank_low, inf_end=self.city.infected, bugsum=self.bugsum, nbugrun=self.nbugrun,
                    picks=dict(self.picks), wound_down=self.wound_down, star_cards=self.star_cards, dealt=self.dealt, gate_raids=self.gate_raids, fr_built=self.fr_built, nfr=len(self.city.fr), dose_end=self.city.doses,
                    m10=self.m10)


def summarize(cs):
    n = len(cs); f = lambda o: round(100 * sum(1 for c in cs if c['outcome'] == o) / n, 1)
    inf_at = {}
    for r in (5, 10, 15, 20, 25, 30):
        v = [c['inf'][r - 1] for c in cs if len(c['inf']) >= r]
        inf_at[r] = (round(stt.mean(v), 2), len(v)) if v else None
    tiers = {}
    for c in cs:
        for t in c['tiers']: tiers[t] = tiers.get(t, 0) + 1
    tot = sum(tiers.values()) or 1
    return dict(n=n, breached=f('BREACHED'), city_lost=f('CITY LOST'), win=f('WIN'), timeout=f('TIMEOUT'), loss=round(f('BREACHED') + f('CITY LOST'), 1),
                runs=round(stt.mean(c['runs'] for c in cs), 1), raids=round(stt.mean(c['raids'] for c in cs), 2), deaths=round(stt.mean(c['deaths'] for c in cs), 2),
                jacks=round(stt.mean(c['jacks'] for c in cs), 2), reclaims=round(stt.mean(c['reclaims'] for c in cs), 2),
                peak_inf=round(stt.mean(c['peak_inf'] for c in cs), 2), inf_at=inf_at, raid_tiers={k: round(100 * v / tot, 1) for k, v in sorted(tiers.items())},
                ghosts=round(stt.mean(c['ghosts'] for c in cs), 2), home_hits=round(stt.mean(c['home_hits'] for c in cs), 2),
                trig={k: round(stt.mean(c['trig'][k] for c in cs), 2) for k in H.TRIG}, final_heat=round(stt.mean(c['heat'] for c in cs), 1))


def run(ncamp, lever_name='base', lever=None, breach_p=None, modes=('careful', 'plan', 'hungry'), bank=None):
    if lever and 'cfg' in lever: CFG.update(lever['cfg'])
    bank = bank or Bank(CFG['NBANK']); out = {}
    for m in modes:
        cs = [Camp(50000 + i, m, bank, lever, breach_p).play() for i in range(ncamp)]
        out[m] = summarize(cs)
    return out


if __name__ == '__main__':
    if sys.argv[1] == 'run':
        n = int(sys.argv[2]); name = sys.argv[3] if len(sys.argv) > 3 else 'base'
        lever = json.loads(sys.argv[4]) if len(sys.argv) > 4 else None
        bp = json.loads(sys.argv[5]) if len(sys.argv) > 5 else None
        if bp: bp = {int(k): v for k, v in bp.items()}
        r = run(n, name, lever, bp); json.dump(dict(lever=lever, breach_p=bp, cfg={k: str(v) for k, v in CFG.items()}, res=r), open('camp_%s.json' % name, 'w'), indent=1)
        for m, s in r.items(): print(name, m, json.dumps({k: v for k, v in s.items() if k != 'inf_at'}), 'INF', s['inf_at'], flush=True)
