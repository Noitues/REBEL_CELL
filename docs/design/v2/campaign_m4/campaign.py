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
           START_SCH=20, ROOKIE=15, MAX_ROSTER=2, HOME_MAX=50, DOSE_EVERY=4, CLEAN=10, REPAIR=15, RUNHP={1: 30, 2: 31, 3: 32, 4: 33},
           STAR_SLOTS=3, STAR_TYPES=6, P_MET=0.10, BUG_RATIO={1: (1.0, 1.29, 1.32), 2: (1.0, 1.29, 1.32), 3: (1.0, 1.13, 1.33)},
           BREACH_P={0: 0.70, 1: 0.60, 2: 0.50}, PLAN=(5, 5, 3), BREACH_RANK=3, MAX_RUNS=80, NBANK=600)
MODE_REWARD = {'careful': dict(E=-1.0, K=-1.0), 'plan': {}, 'hungry': dict(E=5.0, K=6.0)}
TAGS = {1: 'm1', 2: 'v2t2', 3: 'sv3B'}           # T1 start deck, T2 / T3 typical veteran (B1 build, provisional T3 lever)
BUGTAG1 = {0: 'm1', 1: 'gb1t1', 2: 'gb2t1'}      # T1 has measured Bug pools; T2 / T3 scale their pools by the measured Bug ratio


class Bank:
    def __init__(self, n): self.n = n; self.cache = {}; self.pl = {}

    def pools(self, tier, bug):
        k = (tier, bug)
        if k not in self.pl:
            if tier == 1: self.pl[k] = C.pools_for('greedy', M.spec_for(BUGTAG1[bug]), M.ALL)
            else:
                base = C.pools_for('greedy', M.spec_for(TAGS[tier]), M.ALL); f = CFG['BUG_RATIO'][tier][bug]
                self.pl[k] = {sn: [x * f for x in v] for sn, v in base.items()}
        return self.pl[k]

    def cell(self, tier, heat, xe, bug, mode):
        reg = 0 if heat < 50 else (1 if heat < 75 else 2)
        k = (tier, reg, xe, bug, mode)
        if k not in self.cache:
            adj_p = (1 / 3, 2 / 3, 1.0)[reg]
            r0 = dict(C.REWARD); C.REWARD.update(MODE_REWARD[mode])    # careful / hungry = the okay HP-safe planner with Elite / layer-4 Rack values changed
            try:
                self.cache[k] = M.runs2('greedy', self.pools(tier, bug), (9, 9), self.n, 1 + 10000 * xe + 3000 * reg + 100000 * tier + 7 * bug, adj_p,
                                        25.0 * xe, 'plan', CFG['RUNHP'][tier])
            finally:
                C.REWARD.clear(); C.REWARD.update(r0)
        return self.cache[k]

    def draw(self, rng, tier, heat, xe, bug, mode): return rng.choice(self.cell(tier, heat, min(2, xe), min(2, bug), mode))


class Op:
    def __init__(self, i): self.id = i; self.rank = 0; self.wounded = False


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

    # ---------------------------------------------------------------- roster
    def alive(self): return [o for o in self.ops]

    def recruit(self):
        while len(self.ops) < CFG['MAX_ROSTER']:
            if not self.ops: self.ops.append(Op(self.nid)); self.nid += 1; continue
            if self.schem >= CFG['ROOKIE']: self.schem -= CFG['ROOKIE']; self.spent['recruit'] += CFG['ROOKIE']; self.ops.append(Op(self.nid)); self.nid += 1
            else: break

    def pick_op(self, tier):
        ok = [o for o in self.ops if o.rank >= tier - 1 and not o.wounded]
        return min(ok, key=lambda o: (o.rank, o.id)) if ok else None

    # ---------------------------------------------------------------- what to run next
    def next_job(self):
        top = max([o.rank for o in self.ops if not o.wounded] or [-1])
        if top >= CFG['BREACH_RANK'] and len(self.exploits) == 3 and (all(self.claimed[t] >= CFG['PLAN'][t - 1] for t in (1, 2, 3)) or self.runs >= CFG['MAX_RUNS'] - 8):
            return ('breach', 4, None)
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
        return ('patrol', max(1, min(3, top + 1)), None)

    # ---------------------------------------------------------------- one netrun closes
    def netrun(self, kind, tier, site):
        self.runs += 1; gains = []; sinks = 0; retal = False; bug = min(2, self.city.infected)
        if kind == 'breach':
            op = max((o for o in self.ops if o.rank >= CFG['BREACH_RANK'] and not o.wounded), key=lambda o: (o.rank, -o.id))
            self.breach_tries += 1
            win = self.rng.random() < self.breach_p[min(2, self.city.infected)]
            if win: self.outcome = 'WIN'; return None
            self.ops.remove(op); self.deaths += 1; gains.append(CFG['DEATH_BASE'] + 4)
            if self.breach_tries >= 2:
                self.retake = set(self.exploits); self.exploits = set(); self.breach_tries = 0
            return self.close(gains, 0, False)
        op = self.pick_op(tier)
        if op is None: tier = 1; op = self.pick_op(1)
        if kind == 'reclaim':
            pl = self.bank.pools(tier, bug); lost = self.rng.choice(pl['N-'])
            self.reclaims += 1
            if lost < CFG['RUNHP'][tier]: self.city.reclaim(site)
            if not self.lever.get('rc_cadence', True): return None      # M4 rule: a reclaim does not tick the raid cadence (Heat backstop, DOSE counter)
            return self.close([], 0, False)
        rec = self.bank.draw(self.rng, tier, self.hs.heat, self.extra, bug, self.mode); self.extra = 0
        gains.append(rec['elites'] * CFG['ELITE_H'])
        fights = [f for f in rec['fights']]; won = [f for f in fights if f[2] < f[3]]
        if rec['died']:
            self.ops.remove(op); self.deaths += 1; gains.append(CFG['DEATH_BASE'] + tier)
            if rec['k_won']: self.schem += CFG['RACK_SCH'][tier]; self.inc['rack'] += CFG['RACK_SCH'][tier]
            return self.close(gains, 0, False)
        if rec['k_won']: self.schem += CFG['RACK_SCH'][tier]; self.inc['rack'] += CFG['RACK_SCH'][tier]
        cyc = sum((CFG['CYC_ELITE'] if f[0] in ('E', 'K', 'F') else CFG['CYC_FIGHT']) for f in won) * 1.7 ** (tier - 1)
        self.schem += int(cyc * CFG['CYC_KEEP'] / CFG['CYC_PER_SCH']); self.inc['cyc'] += int(cyc * CFG['CYC_KEEP'] / CFG['CYC_PER_SCH'])
        nass = sum(1 for _ in won if self.rng.random() < CFG['ASSET_P'])
        for _ in range(nass): self.city.add_asset(self.rng)
        nd = sum(1 for _ in won for _s in range(CFG['STAR_SLOTS']) if self.rng.random() < CFG['P_MET'] / CFG['STAR_TYPES'])
        self.stars_dose += nd; self.city.doses += nd
        if rec['extracted']: self.jacks += 1; return self.close(gains, 0, False)
        # completed
        op.rank += 1
        if kind == 'netrun':
            gains.append(CFG['RACK_H'][tier]); self.schem += CFG['RACK_SCH'][tier]; self.inc['rack'] += CFG['RACK_SCH'][tier]
            self.city.claim(site); self.claimed[tier] += 1
            if site in RD.EXPLOITS:
                gains.append(CFG['EXPLOIT_H']); retal = self.hs.heat >= 50; self.exploits.add(site); self.retake.discard(site)
            sinks += -RD.OBJ_HEAT.get(site, 0)
        return self.close(gains, sinks, retal)

    def close(self, gains, sinks, retal):
        self.closed += 1
        if self.closed % CFG['DOSE_EVERY'] == 0: self.city.doses += 1
        why = self.hs.netrun(gains, sinks, retal)
        for L in H.MINOR_ELITE:
            if self.hs.heat >= L and L not in self.minor_seen: self.minor_seen.add(L); self.extra += 1
        if why:
            self.trig[why] += 1; self.raid()
        self.hq()
        self.recruit()
        self.inf_log.append(self.city.infected); self.heat_log.append(self.hs.heat)
        return why

    def raid(self):
        self.raids += 1; self.reclaimed = False
        res = self.city.raid(self.rng, self.raids, self.hs.heat, self.lever)
        self.raid_log.append(res['tier'])
        self.ghosts += res['ghost']; self.home_hits += res['home_hits']
        dh = res['heat']
        if res['clean']: dh -= 5; self.schem += res['clean_sch']; self.inc['clean'] += res['clean_sch']
        self.hs.raid(dh)
        if res['breached']: self.outcome = 'BREACHED'
        elif res['city_lost']: self.outcome = 'CITY LOST'

    def hq(self):
        """HQ step (okay player): patch home to full first (home is the loss), then repair sentried DOWN Sites, then CLEAN"""
        c = self.city
        d = min(CFG['HOME_MAX'] - c.home, self.schem); c.home += d; self.schem -= d; self.spent['home'] += d
        for s in sorted(s for s, v in c.owned.items() if v == 'DOWN'):
            if self.schem >= CFG['REPAIR']: self.schem -= CFG['REPAIR']; c.owned[s] = 'OK'; self.spent['repair'] += CFG['REPAIR']
        while c.infected > 0 and self.schem >= CFG['CLEAN']: self.schem -= CFG['CLEAN']; c.infected -= 1; self.spent['clean'] += CFG['CLEAN']

    def play(self):
        while self.outcome is None and self.runs < CFG['MAX_RUNS']:
            kind, tier, site = self.next_job()
            self.netrun(kind, tier, site)
        if self.outcome is None: self.outcome = 'TIMEOUT'
        return dict(inc=self.inc, spent=self.spent, schem_end=self.schem, outcome=self.outcome, runs=self.runs, raids=self.raids, deaths=self.deaths, jacks=self.jacks, reclaims=self.reclaims, heat=self.hs.heat,
                    inf=self.inf_log, heat_log=self.heat_log, trig=self.trig, tiers=self.raid_log, stars_dose=self.stars_dose, ghosts=self.ghosts,
                    home_hits=self.home_hits, peak_inf=max(self.inf_log or [0]), owned=sum(1 for v in self.city.owned.values() if v != 'TAKEN'))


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
