"""M2 task 2: campaign Heat with all adopted rules (Q1 / Q3 / Q4). Extends m1_heat.py (same netrun banks, same Heat sources, same campaign mixes).
Rules in HeatState:
  clean defense -5 (Q1); Rack Heat from the final Rack only (Q4); a MAJOR level re-arms once Heat is 10 below it (Q4); Heat gained inside a raid never flags a level (Q1/Q4)
  and, having crossed there, the level is used up until it re-arms; a raid is queued at close by (priority for the attribution) a MAJOR crossing, retaliation, R Heat GAINED
  since the last raid (gains only: sinks and clean defenses do not delay it), or a backstop of BACKSTOP netruns with none; at most one raid is pending (one per close here).
python m2_heat.py selftest  -> the unit checks;  python m2_heat.py run NCAMP NBANK -> m2_heat.json"""
import sys, json, random, statistics as stt
import m2_core as M, m1_core as C

MAJOR = (25, 50, 75, 100); MINOR_ELITE = (20, 40, 70, 90); REARM = 10
RACK = {1: 2, 2: 3, 3: 5, 4: 8}
DEATH_BASE = 10; ELITE_H = 1; EXPLOIT_H = 5; CLEAN_H = 5; RESP_H = 2
P_CLEAN = 0.6; P_RESP = 0.5; BACKSTOP = 5
MIXES = {
    'fast 8-run': dict(tiers=[1, 1, 1, 2, 2, 2, 3, 4], exploits=3, objectives=[], proxy_from=None),
    'average 24-run': dict(tiers=[1] * 9 + [2] * 8 + [3] * 5 + [4] * 2, exploits=3, objectives=[5, 5, 8, 8], proxy_from=5),
}
TRIG = ('major', 'retaliation', 'heat', 'backstop')


class HeatState:
    def __init__(self, R=15, backstop=BACKSTOP, rearm=REARM, rearm_on=True, raid_flags_ok=False):
        self.R = R; self.backstop = backstop; self.rearm = rearm; self.rearm_on = rearm_on; self.raid_flags_ok = raid_flags_ok
        self.heat = 0; self.armed = {L: True for L in MAJOR}; self.gained = 0; self.since = 0

    def _set(self, new, flag):
        """move Heat to `new` (clamped 0-100); returns the MAJOR levels crossed upward that FLAG a raid (flag=False: raid-internal, the level is used up, nothing flagged)"""
        old = self.heat; new = max(0, min(100, new)); self.heat = new; out = []
        for L in MAJOR:
            if self.armed[L] and old < L <= new:
                self.armed[L] = False
                if flag: out.append(L)
        if self.rearm_on:
            for L in MAJOR:
                if not self.armed[L] and new <= L - self.rearm: self.armed[L] = True
        return out

    def netrun(self, gains, sinks=0, retal=False):
        """a netrun closes: `gains` (positive Heat sources), `sinks` (objective Sites, Proxy Relay); returns the trigger name or None"""
        g = sum(gains); self.gained += g; self.since += 1
        crossed = self._set(self.heat + g - sinks, True)
        if crossed: return 'major'
        if retal: return 'retaliation'
        if self.gained >= self.R: return 'heat'
        if self.since >= self.backstop: return 'backstop'
        return None

    def raid(self, delta):
        """the queued raid plays at HQ: clean -5 / responses +2 are applied inside it (never flag a level); the gain counter and the netrun counter restart"""
        self._set(self.heat + delta, self.raid_flags_ok); self.gained = 0; self.since = 0


class Bank:
    """netrun records (okay = greedy, jack out 9 / 9) by (Adjuster regime, extra Elites, Bug cards, route mode); cells built on demand"""
    def __init__(self, n, tag='m1', bugtags=None, runhp=30):
        self.n = n; self.tags = bugtags or {0: tag}; self.cache = {}; self.pl = {}; self.runhp = runhp

    def cell(self, regime, xe, bug, mode):
        k = (regime, xe, bug, mode)
        if k not in self.cache:
            tag = self.tags.get(bug) or self.tags[0]
            if tag not in self.pl: self.pl[tag] = C.pools_for('greedy', M.spec_for(tag), M.ALL)
            adj_p = 1 / 3 if regime == 'third' else 2 / 3
            self.cache[k] = M.runs2('greedy', self.pl[tag], (9, 9), self.n, 1 + 10000 * xe + (0 if regime == 'third' else 5000), adj_p, 25.0 * xe, mode, self.runhp)
        return self.cache[k]

    def draw(self, rng, heat, xe, bug=0, mode='plan'):
        return rng.choice(self.cell('two' if heat >= 50 else 'third', min(2, xe), bug, mode))


def campaign(bank, mix, seed, R=15, mode='plan', bugs=None, elite_h=ELITE_H, k_heat=0, backstop=BACKSTOP, rearm_on=True):
    """bugs: None | 'managed' | 'unmanaged' (INFECTED model: a dirty raid, 40 %, adds one INFECTED; managed = one is removed per raid by DOSE / CLEAN; Bugs in a netrun = min(2, INFECTED))"""
    rng = random.Random(seed); tiers = mix['tiers']; hs = HeatState(R, backstop, rearm_on=rearm_on)
    flags = []; t2i = 0; t3i = 0; oi = list(mix['objectives'])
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
    minor_seen = set(); extra = 0; infected = 0; log = []; raids = {k: 0 for k in TRIG}; firsts = {}; deaths = 0; jacks = 0; clears = 0; elites = 0; kvis = 0; raid_at = []
    for slot, t in enumerate(tiers):
        attempt = slot + 1; f = flags[slot]
        rec = bank.draw(rng, hs.heat, extra, min(2, infected) if bugs else 0, mode); extra = 0
        gains = [rec['elites'] * elite_h]; elites += rec['elites']
        if rec['k_visited'] and k_heat: gains.append(k_heat)
        kvis += rec['k_visited']
        cleared = rec['f_cleared']
        if cleared: gains.append(RACK[t])
        if rec['died']: gains.append(DEATH_BASE + t); deaths += 1
        if rec['extracted']: jacks += 1
        retal = False; sinks = 0
        if cleared:
            clears += 1
            if f['exploit']: gains.append(EXPLOIT_H); retal = hs.heat >= 50
            sinks += f['obj']
            if mix['proxy_from'] and attempt >= mix['proxy_from']: sinks += 1
        why = hs.netrun(gains, sinks, retal)
        for L in (25, 50, 75, 100):
            if hs.heat >= L and L not in firsts: firsts[L] = attempt
        for L in MINOR_ELITE:
            if hs.heat >= L and L not in minor_seen: minor_seen.add(L); extra += 1
        if why:
            raids[why] += 1; raid_at.append(attempt)
            clean = rng.random() < P_CLEAN
            dr = -CLEAN_H if clean else 0
            if rng.random() < P_RESP: dr += RESP_H
            hs.raid(dr)
            if bugs:
                if not clean: infected += 1
                if bugs == 'managed' and infected > 0: infected -= 1
            for L in (25, 50, 75, 100):
                if hs.heat >= L and L not in firsts: firsts[L] = attempt
        log.append(hs.heat)
    return dict(log=log, firsts=firsts, raids=raids, total=sum(raids.values()), deaths=deaths, jacks=jacks, clears=clears, final=hs.heat, peak=max(log), elites=elites, kvis=kvis,
                raid_at=raid_at)


def pq(v, q):
    s = sorted(v); return s[min(len(s) - 1, int(q * (len(s) - 1)))]


def run_variant(bank, mname, ncamp, **kw):
    mix = MIXES[mname]; cs = [campaign(bank, mix, 7000 + i, **kw) for i in range(ncamp)]
    n = len(mix['tiers']); byrun = []
    for r in range(n):
        v = [c['log'][r] for c in cs]; byrun.append((round(stt.mean(v), 1), pq(v, 0.1), pq(v, 0.9)))
    tot = [c['total'] for c in cs]
    return dict(byrun=byrun, raids=round(stt.mean(tot), 2), raids_p10=pq(tot, 0.1), raids_p90=pq(tot, 0.9),
                by={k: round(stt.mean(c['raids'][k] for c in cs), 2) for k in TRIG},
                reach={L: round(100 * sum(1 for c in cs if L in c['firsts']) / len(cs)) for L in (50, 75, 100)},
                final=(round(stt.mean(c['final'] for c in cs), 1), pq([c['final'] for c in cs], 0.1), pq([c['final'] for c in cs], 0.9)),
                peak=(round(stt.mean(c['peak'] for c in cs), 1), pq([c['peak'] for c in cs], 0.1), pq([c['peak'] for c in cs], 0.9)),
                deaths=round(stt.mean(c['deaths'] for c in cs), 2), jacks=round(stt.mean(c['jacks'] for c in cs), 2), clears=round(stt.mean(c['clears'] for c in cs), 2),
                elites=round(stt.mean(c['elites'] for c in cs), 2), kvis=round(stt.mean(c['kvis'] for c in cs), 2),
                first={L: (pq([c['firsts'][L] for c in cs if L in c['firsts']], 0.5) if any(L in c['firsts'] for c in cs) else None) for L in (50, 75, 100)})


# ---------------- unit checks: each new rule fires in the model ----------------
def selftest():
    bad = []; log = []
    def chk(name, ok):
        log.append((name, ok))
        if not ok: bad.append(name)
    class Fake:
        def __init__(s, rec): s.rec = rec
        def draw(s, *a, **k): return s.rec
    one = lambda t: dict(tiers=[t], exploits=0, objectives=[], proxy_from=None)
    rec = dict(elites=0, k_visited=True, k_won=True, f_cleared=False, died=False, extracted=False)
    c = campaign(Fake(rec), one(1), 1)
    chk('layer-4 Rack adds no Heat', c['final'] == 0)
    c = campaign(Fake(dict(rec, f_cleared=True)), one(3), 1, R=999, backstop=99)
    chk('final Rack adds its tier Heat (T3: +5)', c['final'] == 5 and c['raids']['heat'] == 0)
    h = HeatState(); h.heat = 40; h.raid(-5); chk('clean defense -5', h.heat == 35)
    h = HeatState(R=99); w = h.netrun([26]); chk('MAJOR 25 flags a raid', w == 'major' and h.armed[25] is False)
    h.raid(0); h._set(20, True); chk('not re-armed at 20 (5 below)', h.armed[25] is False)
    h._set(15, True); chk('re-armed at 15 (10 below)', h.armed[25] is True)
    w = h.netrun([11]); chk('a re-armed level fires again', w == 'major')
    h2 = HeatState(R=99); h2.netrun([26]); h2.raid(0); h2._set(20, True); w = h2.netrun([6]); chk('crossing again without re-arm flags nothing', w is None)
    h = HeatState(R=99); h.heat = 24; r = h._set(27, False); chk('raid-internal crossing flags nothing', r == [] and h.armed[25] is False)
    h = HeatState(R=99); h.heat = 23; h.raid(+2); chk('raid() crossing 25 (23 + 2) flags nothing', h.heat == 25 and h.armed[25] is False)
    w = h.netrun([1]); chk('next close: already above 25, no flag', w is None)
    h = HeatState(R=15, backstop=99); w1 = h.netrun([8]); w2 = h.netrun([7]); chk('gains accumulate to R and queue a raid', w1 is None and w2 == 'heat')
    h = HeatState(R=15, backstop=99); h.netrun([8]); w = h.netrun([6], sinks=5); chk('a sink does not delay it: 14 gained < 15, no raid', w is None and h.gained == 14)
    w = h.netrun([2]); chk('and one more gain reaches it', w == 'heat')
    h = HeatState(R=15, backstop=99); h.netrun([8]); h.raid(-5); chk('raid() restarts the gain counter', h.gained == 0)
    h = HeatState(R=15, backstop=99); h.netrun([14]); h.raid(+2); chk('raid-internal Heat is not a gain toward the next R', h.gained == 0)
    h = HeatState(R=99, backstop=5); ws = [h.netrun([0]) for _ in range(5)]; chk('backstop fires on the 5th netrun with no raid', ws[:4] == [None] * 4 and ws[4] == 'backstop')
    h = HeatState(R=15, backstop=1); w = h.netrun([30], retal=True); chk('major outranks the rest; one raid per close', w == 'major')
    h = HeatState(R=15, backstop=1); w = h.netrun([16], retal=True); chk('retaliation outranks heat step and backstop', w == 'retaliation')
    h = HeatState(R=15, backstop=1); w = h.netrun([16]); chk('heat step outranks backstop', w == 'heat')
    # determinism: same seed, same campaign
    class B2:
        def draw(s, rng, *a, **k): return dict(elites=rng.randrange(3), k_visited=False, f_cleared=rng.random() < .8, died=rng.random() < .1, extracted=False)
    a = campaign(B2(), MIXES['fast 8-run'], 5); b = campaign(B2(), MIXES['fast 8-run'], 5); chk('seeded campaign replays identically', a == b)
    for n, ok in log: print(('PASS ' if ok else 'FAIL ') + n)
    print('SELFTEST', 'PASS' if not bad else 'FAIL %s' % bad); return not bad


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == 'selftest': sys.exit(0 if selftest() else 1)
