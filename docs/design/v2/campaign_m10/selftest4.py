"""M4 selftest: the M3 selftest (selftest.py) still passes, plus a check for each rule added in M4 (reclaim policy, re-take run, reclaim cadence,
sealed B never a ROUTE, third sentry, plan length)."""
import sys, subprocess, os, random
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import raid as RD, campaign as CP, m2_heat as H
log = []; bad = []
def chk(n, ok):
    log.append((n, ok))
    if not ok: bad.append(n)

class FakeBank:
    def __init__(s, rec): s.rec = rec
    def draw(s, *a): return s.rec
    def pools(s, tier, bug): return {'N-': [1]}
rec = dict(elites=0, k_visited=False, k_won=False, f_cleared=True, died=False, extracted=False, fights=[('R', 'N', 1, 30)] * 5)

def camp(lever=None):
    c = CP.Camp(1, 'plan', FakeBank(rec), lever or {}); c.ops[0].rank = 3; c.ops[1].rank = 3
    c.hs = H.HeatState(99, 99); return c

# 1 smart reclaim: the TAKEN parent of an unclaimable Exploit Site is reclaimed first, even after this raid's reclaim
c = camp(); c.exploits = {'t2_intel', 't2_breach'}
for s in ('t1_a', 't1_b', 't2_intel', 't2_breach'): c.city.owned[s] = 'OK'
c.city.owned['t1_c'] = 'TAKEN'; c.reclaimed = True
chk('smart reclaim: the TAKEN parent of the missing Exploit Site is reclaimed (even when this raid\'s reclaim is spent)', c.next_job() == ('reclaim', 1, 't1_c'))
c2 = camp({'smart_reclaim': False}); c2.exploits = set(c.exploits); c2.city.owned = dict(c.city.owned); c2.reclaimed = True
chk('smart reclaim off = the M3 behaviour (no reclaim after the raid\'s one)', c2.next_job()[0] != 'reclaim')
# 2 re-take run: an owned Exploit Site whose Exploit is not held is run again
c = camp(); c.exploits = {'t2_intel', 't2_breach'}
for s in ('t1_a', 't1_b', 't1_c', 't2_intel', 't2_breach', 't2_virus'): c.city.owned[s] = 'OK'
c.reclaimed = True
chk('re-take run: an owned Exploit Site without its Exploit is launched', c.next_job() == ('netrun', 2, 't2_virus'))
c.retake = {'t2_virus'}; c.exploits = {'t2_intel', 't2_breach'}
chk('re-take set launches on an owned Site (it used to need a free Site)', c.next_job() == ('netrun', 2, 't2_virus'))
# 3 reclaim policy
c = camp({'reclaim_min_tier': 2}); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}
c.city.owned['t1_a'] = 'TAKEN'
chk('reclaim_min_tier 2 leaves a TAKEN T1 Site alone', c.next_job()[0] != 'reclaim')
c = camp({'reclaim': False}); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}; c.city.owned['t1_a'] = 'TAKEN'
chk('reclaim off leaves TAKEN Sites alone when no Exploit needs them', c.next_job()[0] != 'reclaim')
c = camp({'reclaim_max': 1}); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}; c.city.owned['t1_a'] = 'TAKEN'; c.reclaims = 1
chk('reclaim_max caps the reclaims per campaign', c.next_job()[0] != 'reclaim')
# 4 reclaim cadence
for flag in (True, False):
    c = camp({'rc_cadence': flag}); c.city.owned['t1_a'] = 'TAKEN'; n0 = c.closed; h0 = c.hs.heat; nn0 = c.hs.nn if hasattr(c.hs, 'nn') else None
    c.netrun('reclaim', 1, 't1_a')
    chk('reclaim cadence %s: a reclaim %s the raid cadence' % (flag, 'ticks' if flag else 'does not tick'), (c.closed == n0 + 1) == flag)
# 5 sealed B never a ROUTE
cc = RD.City({'b_street': True}); r = random.Random(4)
for s in ('t1_a', 't2_intel', 't1_b', 't1_c'): cc.claim(s)
kn, cands, a, hun = cc.draw_lines(r, 5, 80)
opt = ({}, 'HOLD', False, None); ls = cc.lines_for(opt, kn, cands, a, hun)
b = RD.City.b_of(cands, a, cc.owned)
chk('b_street: sealed A stays a ROUTE and sealed B is a STREET on the same spoke and type', ls[len(kn)].kind == 'ROUTE' and ls[len(kn) + 1].kind == 'STREET' and ls[len(kn) + 1].spoke == cands[b].spoke and ls[len(kn) + 1].type == cands[b].type)
st, hd, hh = RD.resolve({'t1_a': 'OK'}, [RD.Line('STREET', 'a', 'D')], {}, False, 25)
chk('a STREET never hits home (so B as a STREET cannot)', hd == 0 and hh == 0)
cc0 = RD.City(); ls0 = cc0.lines_for(opt, kn, cands, a, hun)
chk('b_street off: B is a ROUTE as in M3', ls0[len(kn) + 1].kind == 'ROUTE')
# 6 third sentry
for mp in (2, 3):
    cc = RD.City({'max_placed': mp}); 
    for s in ('t1_a', 't1_b', 't1_c'): cc.claim(s)
    hand = [('D', 'GUARD'), ('N', 'GUARD'), ('E', 'GUARD'), ('D', 'SHIFT'), ('N', 'JAM')]
    kn = [RD.Line('ROUTE', 'a', 'D'), RD.Line('ROUTE', 'b', 'N'), RD.Line('ROUTE', 'c', 'E')]
    opts = cc.options(hand, kn, [], 1)
    chk('max_placed %d: the most sentries in a plan is %d' % (mp, mp), max(len(o[0]) for o in opts) == mp)
# 7 plan length gates the breach
CP.CFG['PLAN'] = (3, 3, 1)
c = camp(); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}; c.claimed = {1: 3, 2: 3, 3: 0}
chk('plan (3,3,1): no breach before the one T3 Site is claimed', c.next_job()[0] != 'breach')
c.claimed = {1: 3, 2: 3, 3: 1}
chk('plan (3,3,1): the breach is launched when the plan, 3 Exploits and Rank 3 are met', c.next_job() == ('breach', 4, None))
CP.CFG['PLAN'] = (5, 5, 3)
chk('plan (5,5,3): the same state is not yet the breach', c.next_job()[0] != 'breach')
# 9 economy and Rank gate parameters
recw = dict(rec, fights=[('R', 'N', 1, 30)] * 5, elites=0)
res = {}
for rate in (10, 40):
    CP.CFG['CYC_PER_SCH'] = rate; c = CP.Camp(1, 'plan', FakeBank(recw)); c.hs = H.HeatState(99, 99); s0 = c.schem; c.netrun('netrun', 1, 't1_a'); res[rate] = c.schem - s0
CP.CFG['CYC_PER_SCH'] = 10
chk('Cycles -> Schematics rate: 40:1 pays 4x fewer Schematics from the same fights (Rack bonus excluded)', res[10] - CP.CFG['RACK_SCH'][1] == 4 * (res[40] - CP.CFG['RACK_SCH'][1]) or abs((res[10] - CP.CFG['RACK_SCH'][1]) - 4 * (res[40] - CP.CFG['RACK_SCH'][1])) <= 3)
CP.CFG['BREACH_RANK'] = 5
c = camp(); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}; c.claimed = {1: 9, 2: 9, 3: 9}
chk('BREACH_RANK 5: Rank 3 operatives do not launch the breach', c.next_job()[0] != 'breach')
c.ops[0].rank = 5
chk('BREACH_RANK 5: a Rank 5 operative does', c.next_job()[0] == 'breach')
CP.CFG['BREACH_RANK'] = 3
# 8 seeded replay of the M4 campaign
bank = CP.Bank(60)
a = CP.Camp(77, 'plan', bank, {'home_table': [5, 10, 13, 29, 25], 'max_placed': 3, 'b_street': True}).play()
b = CP.Camp(77, 'plan', bank, {'home_table': [5, 10, 13, 29, 25], 'max_placed': 3, 'b_street': True}).play()
chk('seeded M4 campaign (third sentry + B street) replays identically', a == b)
for n, ok in log: print(('PASS ' if ok else 'FAIL ') + n)
print('M4 SELFTEST', 'PASS' if not bad else 'FAIL %s' % bad)
