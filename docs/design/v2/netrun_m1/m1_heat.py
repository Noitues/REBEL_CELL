"""M1 task 3: campaign Heat budget (not Godot). Netrun visits come from the composed netruns of task 1 (okay = greedy, jack out at HP < 9 after the layer-4 Rack and
after layer 6, E12 pools). Heat numbers: GDD 4.4 / 11.4, content/config/campaign_config.tres (read-only), scripts/core/solace_tide_rules.gd (netrun_complete, close, add_heat).
python m1_heat.py [NCAMP] [BANK]  -> heat.json"""
import sys, json, random, statistics as stt
import m1_core as C

NCAMP = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
BANK = int(sys.argv[2]) if len(sys.argv) > 2 else 1500
RACK = {1: 2, 2: 3, 3: 5, 4: 8}                      # rack_heat_by_tier
MAJOR = (25, 50, 75, 100)                            # MAJOR + PURGE levels (heat_band_levels)
MINOR_ELITE = (20, 40, 70, 90)                       # one extra Elite on the next netrun's map
DEATH_BASE = 10; ELITE_H = 1; EXPLOIT_H = 5; CLEAN_H = 5; RESP_H = 2; GHOST_H = 5
RAID_EVERY = 3                                       # solace_tide_raid_every
P_CLEAN = 0.6                                        # brief: assume 60 % of raids clean (the code has no player model)
P_RESP = 0.5                                         # assumption: half the raids use a card response (+2); the ghost (+5) is not used
MIXES = {
    'fast 8-run': dict(tiers=[1, 1, 1, 2, 2, 2, 3, 4], exploits=3, objectives=[], proxy_from=None),
    'average 24-run': dict(tiers=[1] * 9 + [2] * 8 + [3] * 5 + [4] * 2, exploits=3, objectives=[5, 5, 8, 8], proxy_from=5),
}
OBJ_SLOTS = {5: ('t2', [0, 1]), 8: ('t3', [0, 1])}  # -5, -5 on the first two T2 slots after the exploit slots (T2 #4, #5); -8, -8 on the first two T3 slots


class Bank:
    """netrun records (okay play, jack out 9 / 9) by (Adjuster share of Routers, extra Elites on the map)"""
    def __init__(self, n, jack=(9, 9)):
        self.pools = C.pools_for('greedy'); self.d = {}
        for adj_p, tag in ((1 / 3, 'third'), (2 / 3, 'two')):
            for xe in (0, 1, 2):
                self.d[(tag, xe)] = C.runs('greedy', self.pools, jack, n, 1 + 10000 * xe + (0 if tag == 'third' else 5000), adj_p, 25.0 * xe, ghost=False)

    def draw(self, rng, heat, extra_elites, tier=1):
        return rng.choice(self.d[('two' if heat >= 50 else 'third', min(2, extra_elites))])


def add(heat, d, gain_pct):
    if d > 0 and gain_pct: d = int(d * (100 + gain_pct) / 100.0 + 0.5)
    return max(0, min(100, heat + d))


def campaign(bank, mix, seed, lever_a=False, lever_b=False, ice5=False, quota=False, max_attempts=60):
    rng = random.Random(seed); gain = 10 if ice5 else 0
    objs = list(mix['objectives'])
    if ice5 and objs: objs.remove(5)                     # ICE 1-4: one Heat-objective Site fewer (the first -5)
    tiers = list(mix['tiers']); heat = 0; seen = set(); minor_seen = set(); count = 0
    t2n = 0; t3n = 0; log = []; raids = dict(cadence=0, major=0, retaliation=0); firsts = {}; deaths = 0; jacks = 0; clears = 0; pending_retal = False
    queue = list(tiers); attempt = 0; done_idx = 0
    # slot flags: exploit on the first 3 T2 slots, objectives on the next T2 / first T3 slots
    flags = []; t2i = 0; t3i = 0; oi = list(objs)
    for t in tiers:
        f = dict(exploit=False, obj=0)
        if t == 2:
            if t2i < mix['exploits']: f['exploit'] = True
            elif oi and oi[0] == 5 and t2i < mix['exploits'] + 2: f['obj'] = oi.pop(0)
            t2i += 1
        if t == 3:
            if oi and oi[0] == 8 and t3i < 2: f['obj'] = oi.pop(0)
            t3i += 1
        flags.append(f)
    if ice5 and objs and 5 not in objs: pass
    slot = 0
    extra_elites = 0
    ncomp = 0
    while slot < len(tiers) and attempt < (max_attempts if quota else len(tiers)):
        t = tiers[slot]; f = flags[slot]; attempt += 1
        rec = bank.draw(rng, heat, extra_elites, t); extra_elites = 0
        h0 = heat; d = rec['elites'] * ELITE_H
        if rec['k_won'] and not lever_a: d += RACK[t]
        cleared = rec['f_cleared']
        if cleared: d += RACK[t]
        if rec['died']: d += DEATH_BASE + t; deaths += 1
        if rec['extracted']: jacks += 1
        retal = False
        if cleared:
            clears += 1
            if f['exploit']: d += EXPLOIT_H; retal = heat >= 50
        heat = add(heat, d, gain)
        if cleared:
            ncomp += 1
            if f['obj']: heat = add(heat, -f['obj'], 0)
            if mix['proxy_from'] and (attempt >= mix['proxy_from']): heat = add(heat, -1, 0)
        if retal: pending_retal = True
        new = [L for L in MAJOR if heat >= L and L not in seen]
        for L in MINOR_ELITE:
            if heat >= L and L not in minor_seen: minor_seen.add(L); extra_elites += 1
        seen.update(new); count += 1
        for L in (50, 75, 100):
            if heat >= L and L not in firsts: firsts[L] = attempt
        for L in (25,):
            if heat >= L and L not in firsts: firsts[L] = attempt
        why = 'major' if new else ('retaliation' if pending_retal else ('cadence' if count >= RAID_EVERY else None))
        if why:
            raids[why] += 1; count = 0; pending_retal = False
            clean = rng.random() < P_CLEAN
            dr = (-CLEAN_H if lever_b else CLEAN_H) if clean else 0
            if rng.random() < P_RESP: dr += RESP_H
            heat = add(heat, dr, gain)
            for L in (50, 75, 100):                     # crossed inside a raid: counted as reached now, queues at the next close
                if heat >= L and L not in firsts: firsts[L] = attempt
        log.append(heat)
        if cleared or not quota: slot += 1
    raids_total = sum(raids.values())
    return dict(log=log, firsts=firsts, raids=raids, raids_total=raids_total, deaths=deaths, jacks=jacks, attempts=attempt, clears=clears, final=heat, peak=max(log) if log else 0, done=slot >= len(tiers))


def pq(v, q):
    s = sorted(v); return s[min(len(s) - 1, int(q * (len(s) - 1)))]


def run_variant(bank, mname, **kw):
    mix = MIXES[mname]; C_ = [campaign(bank, mix, 7000 + i, **kw) for i in range(NCAMP)]
    n = max(len(c['log']) for c in C_)
    byrun = []
    for r in range(n):
        v = [c['log'][r] if r < len(c['log']) else c['log'][-1] for c in C_]
        byrun.append((round(stt.mean(v), 1), pq(v, 0.1), pq(v, 0.9)))
    first = {}
    for L in (50, 75, 100):
        xs = [c['firsts'][L] for c in C_ if L in c['firsts']]
        first[L] = dict(share=round(100 * len(xs) / len(C_)), median=pq(xs, 0.5) if xs else None, p10=pq(xs, 0.1) if xs else None, p90=pq(xs, 0.9) if xs else None)
    return dict(byrun=byrun, first=first, raids=round(stt.mean(c['raids_total'] for c in C_), 2),
                raids_by={k: round(stt.mean(c['raids'][k] for c in C_), 2) for k in ('cadence', 'major', 'retaliation')},
                deaths=round(stt.mean(c['deaths'] for c in C_), 2), jacks=round(stt.mean(c['jacks'] for c in C_), 2), attempts=round(stt.mean(c['attempts'] for c in C_), 1),
                clears=round(stt.mean(c['clears'] for c in C_), 1), final=(round(stt.mean(c['final'] for c in C_), 1), pq([c['final'] for c in C_], 0.1), pq([c['final'] for c in C_], 0.9)),
                peak=(round(stt.mean(c['peak'] for c in C_), 1), pq([c['peak'] for c in C_], 0.1), pq([c['peak'] for c in C_], 0.9)),
                finished=round(100 * sum(c['done'] for c in C_) / len(C_)))


if __name__ == '__main__':
    bank = Bank(BANK)
    # bank sanity (okay play, T1 Adjuster regime): survive / clear / extract
    print('bank third/0:', C.summ(bank.d[('third', 0)]), flush=True)
    out = dict(bank={'%s|%d' % k: C.summ(v) for k, v in bank.d.items()}, assumptions=dict(P_CLEAN=P_CLEAN, P_RESP=P_RESP, RAID_EVERY=RAID_EVERY))
    LEV = {'baseline': {}, 'a_final_rack_only': dict(lever_a=True), 'b_clean_minus5': dict(lever_b=True), 'c_both': dict(lever_a=True, lever_b=True),
           'ice5_baseline': dict(ice5=True), 'ice5_c_both': dict(ice5=True, lever_a=True, lever_b=True)}
    for mname in MIXES:
        for lname, kw in LEV.items():
            for q in (False, True):
                key = f"{mname}|{lname}|{'quota' if q else 'fixed'}"
                out[key] = run_variant(bank, mname, quota=q, **kw)
                print(key, 'final', out[key]['final'], 'first', out[key]['first'], 'raids', out[key]['raids'], flush=True)
    json.dump(out, open('heat.json', 'w'), indent=1)
