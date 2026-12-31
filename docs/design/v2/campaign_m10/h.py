"""M4 harness: instrumented campaigns. Per-attempt log: kind, tier, outcome, top rank."""
import sys, json, statistics as stt, collections
sys.dont_write_bytecode = True
import campaign as CP, raid as RD

BP = {0: 0.922, 1: 0.787, 2: 0.643}
PURGE = [5, 10, 13, 29, 25]

class ICamp(CP.Camp):
    def __init__(s, *a, **k):
        super().__init__(*a, **k); s.log = []; s.first_breach = None
    def netrun(s, kind, tier, site):
        d0, j0, cl0 = s.deaths, s.jacks, s.claimed.copy(); top = max([o.rank for o in s.ops if not o.wounded] or [-1]); r0 = s.runs
        if kind == 'breach' and s.first_breach is None: s.first_breach = s.runs + 1
        res = super().netrun(kind, tier, site)
        if s.deaths > d0: out = 'death'
        elif s.jacks > j0: out = 'jack'
        elif kind == 'reclaim': out = 'reclaim'
        elif kind == 'breach': out = 'breach'
        elif site is None: out = 'patrol'
        elif any(s.claimed[t] > cl0[t] for t in (1, 2, 3)): out = 'claim'
        else: out = 'other'
        s.log.append((kind, tier, out, top, site))
        return res
    def play(s):
        r = super().play(); r['log'] = s.log; r['first_breach'] = s.first_breach; r['claimed'] = dict(s.claimed); return r

def campaigns(n, mode, bank, lever, bp=BP, cls=ICamp):
    return [cls(50000 + i, mode, bank, lever, bp).play() for i in range(n)]

def stats(cs):
    n = len(cs); out = {}
    f = lambda o: round(100 * sum(1 for c in cs if c['outcome'] == o) / n, 1)
    out['loss'] = round(f('BREACHED') + f('CITY LOST'), 1); out['win'] = f('WIN'); out['stall'] = f('TIMEOUT')
    reached = [c['first_breach'] for c in cs if c.get('first_breach')]
    out['att'] = round(stt.mean(reached), 1) if reached else None; out['reach%'] = round(100 * len(reached) / n, 1)
    out['fast'] = min(reached) if reached else None
    out['p10'] = sorted(reached)[len(reached)//10] if reached else None
    out['runs'] = round(stt.mean(c['runs'] for c in cs), 1)
    out['home_hits_raid'] = round(sum(c['home_hits'] for c in cs) / max(1, sum(c['raids'] for c in cs)), 2)
    out['raids'] = round(stt.mean(c['raids'] for c in cs), 1)
    return out

def breakdown(cs):
    tot = collections.Counter(); n = len(cs)
    for c in cs:
        for kind, tier, out, top, site in c['log']:
            if c.get('first_breach') and False: pass
            key = (kind if kind != 'netrun' else 'netrun', tier, out); tot[key] += 1
    return {k: round(v / n, 2) for k, v in sorted(tot.items())}
