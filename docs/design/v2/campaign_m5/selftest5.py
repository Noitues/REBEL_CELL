"""M5 selftest: the M3 and M4 selftests still pass (run as subprocesses), plus one check per rule added in M5."""
import sys, subprocess, os, random
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import raid as RD, campaign as CP, m2_heat as H, m1_core as C
log = []; bad = []


def chk(n, ok):
    log.append((n, ok))
    if not ok: bad.append(n)


for fn, tag in (('selftest.py', 'SELFTEST PASS'), ('selftest4.py', 'M4 SELFTEST PASS')):
    r = subprocess.run([sys.executable, os.path.join(HERE, fn)], capture_output=True, text=True, cwd=HERE, timeout=900)
    chk('%s still passes' % fn, tag in r.stdout and r.returncode == 0)


class FakeBank:
    def __init__(s, rec): s.rec = rec
    def draw(s, *a): return s.rec
    def pools(s, tier, bug): return {'N-': [1]}


rec = dict(elites=0, k_visited=False, k_won=False, f_cleared=True, died=False, extracted=False, fights=[('R', 'N', 1, 30)] * 5)
CP.CFG['PLAN'] = (4, 3, 2)
M5L = dict(home_table=[5, 10, 13, 25, 25], clean_rule='sites', inf_hand_cap=2, no_deploy_jamb=True, no_patrol=True, breach_t3=True, station=True, cool=True)


def camp(lever=None, rk=3):
    c = CP.Camp(1, 'plan', FakeBank(rec), dict(lever or {})); c.ops[0].rank = rk; c.ops[1].rank = rk; c.hs = H.HeatState(99, 99); return c


# 1 clean = no Site newly TAKEN (a home hit still counts as clean)
def empty_raid(lever, heat=0):
    cc = RD.City(dict(lever, kit=0)); return cc.raid(random.Random(3), 1, heat, cc.lever)


r_new = empty_raid(dict(clean_rule='sites')); r_old = empty_raid({})
chk('clean rule: a home hit with no Site taken is clean (M5) and was not clean before', r_new['home_dmg'] > 0 and r_new['clean'] and not r_old['clean'])
cc = RD.City(dict(clean_rule='sites', kit=0))
for s in ('t1_a', 't1_b', 't1_c', 't1_d', 't1_e', 't1_f', 't1_g', 't1_h'): cc.claim(s)
res = [cc.raid(random.Random(i), 1, 90, cc.lever) for i in range(1)]
chk('clean rule: a raid that newly TAKES a Site is not clean', all((not r['clean']) == bool(r['taken']) for r in res))
# 2 home hit table 5 / 10 / 13 / 25 / 25
tab = [5, 10, 13, 25, 25]
chk('home hit by band 5 / 10 / 13 / 25 / 25 (monotone)', [empty_raid(dict(home_table=tab), h)['home_dmg'] for h in (0, 30, 60, 80, 100)] == tab and tab == sorted(tab))
# 3 INFECTED hand cap
cc = RD.City({'inf_hand_cap': 2}); cc.infected = 6
chk('at most 2 INFECTED are dealt into the raid deck', sum(1 for _, v in cc.deck() if v == 'INFECTED') == 2)
cc2 = RD.City({}); cc2.infected = 6
chk('no cap = all INFECTED in the deck (M4)', sum(1 for _, v in cc2.deck() if v == 'INFECTED') == 6)
cc = RD.City({'inf_hand_cap': 2, 'kit': 0}); cc.infected = 9
chk('CITY LOST still counts every INFECTED card (cap or not)', cc.raid(random.Random(1), 1, 0, cc.lever)['city_lost'])
# 4 responses HOLD / SHIFT / JAM only
hand = [('D', 'GUARD'), ('N', 'GUARD'), ('D', 'SHIFT'), ('N', 'JAM'), ('E', 'GUARD')]
kn = [RD.Line('ROUTE', 'a', 'D'), RD.Line('ROUTE', 'b', 'N'), RD.Line('ROUTE', 'c', 'E')]
for lev, expect in (({'no_deploy_jamb': True}, {'SHIFT', 'JAM'}), ({}, {'SHIFT', 'JAM', 'JAM_B', 'DEPLOY'})):
    cc = RD.City(lev)
    for s in ('t1_a', 't1_b', 't1_c'): cc.claim(s)
    o1 = cc.options(hand, kn, [], 1); full = [o for o in o1 if len(o[0]) == 2][0]
    names = {o[1] for o in cc.options(hand, kn, [], 2, full)}
    chk('responses %s' % sorted(expect), names == expect)
# 5 no patrols
c = camp({'no_patrol': True}); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}; c.claimed = {1: 9, 2: 9, 3: 9}
for s in RD.SITES: c.city.owned[s] = 'OK'
c.ops[0].rank = 0; c.ops[1].rank = 0
chk('no patrol: nothing to run = wait at HQ (idle), not a patrol', c.next_job()[0] == 'idle')
c = camp({}); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}; c.claimed = {1: 9, 2: 9, 3: 9}
for s in RD.SITES: c.city.owned[s] = 'OK'
c.ops[0].rank = 0; c.ops[1].rank = 0
chk('patrol off-switch is the M5 lever only (M4 still patrols)', c.next_job()[0] == 'patrol')
c = camp({'no_patrol': True}); n0 = c.runs; c.netrun('idle', 1, None)
chk('an idle step gains no Rank, no DOSE and no Site', c.ops[0].rank == 3 and c.city.doses == 0 and not c.city.owned and c.runs == n0 + 1)
# 6 no Mainframe DOSE: HQ never buys a DOSE
c = camp(M5L); c.schem = 500; c.city.home = 10; c.city.doses = 0; c.hq()
chk('HQ spends Schematics on home / repairs / CLEAN / COOL only: no DOSE is ever bought', c.city.doses == 0 and 'dose' not in ' '.join(c.spent.keys()).lower())


# 7 breach from an owned T3 Site
def ready(lev):
    c = camp(lev); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}; c.claimed = {1: 4, 2: 3, 3: 2}; return c


c = ready(M5L)
for s in ('t1_a', 't2_intel'): c.city.owned[s] = 'OK'
c.city.owned['t3_core'] = 'TAKEN'
chk('breach needs a live T3 Site: with only a TAKEN one the next job is not the breach', c.next_job()[0] != 'breach')
j = c.next_job()
chk('...and the next job reclaims / runs toward a T3 Site', j[0] in ('reclaim', 'netrun') and j[2] == 't3_core')
c.city.owned['t3_core'] = 'DOWN'
chk('a DOWN T3 Site still launches the breach', c.next_job() == ('breach', 4, None))
c = ready({}); chk('M4 breach did not need a T3 Site', c.next_job() == ('breach', 4, None))
# 8 the 7-fight breach
import t3, breach
lad = t3.ladder(6, 1)
chk('7-fight ladder: 6 Routers + 1 Elite, 2 ward rests, mini-boss Rack, Core', lad.count('N') == 6 and lad.count('E') == 1 and lad.count('H') == 2 and lad[-2:] == ['R', 'C'])
sv = [breach.surv(t3.pools('greedy', k), lad, n=20000)[0] for k in (0, 1, 2)]
sv5 = breach.surv(t3.pools('greedy', 0), t3.ladder(4, 1), n=20000)[0]
chk('breach survival falls with INFECTED (%s) and 7 fights are harder than 5 (%.2f vs %.2f)' % ([round(x, 3) for x in sv], sv[0], sv5), sv[0] > sv[1] > sv[2] and sv5 - sv[0] > 0.15)
svc = breach.surv(t3.pools('greedy', 1), lad, n=20000, p=0.5, f=0.64)[0]
chk('an Elite chip raises breach survival (%.3f > %.3f)' % (svc, sv[1]), svc > sv[1])
chk('breach_p used by the campaign sim are the 7-fight numbers', abs(sv[0] - 0.7103) < 0.02 and abs(sv[1] - 0.5416) < 0.02 and abs(sv[2] - 0.3971) < 0.02)
# 9 Elite chip: chip off replays M4, chip on lowers the HP lost per fight
b0 = CP.Bank(200); b1 = CP.Bank(200, chip_p=1.0)
r0 = b0.cell(2, 0, 0, 0, 'plan'); r0b = CP.Bank(200).cell(2, 0, 0, 0, 'plan'); r1 = b1.cell(2, 0, 0, 0, 'plan')
chk('chip off replays the M4 bank record for record', r0 == r0b)
tot = lambda R: sum(sum(f[2] for f in r['fights']) for r in R) / max(1, sum(len(r['fights']) for r in R))
chk('chip on: Elites give chips (%d) and the mean HP lost per fight falls (%.2f < %.2f)' % (sum(r.get('chips', 0) for r in r1), tot(r1), tot(r0)), sum(r.get('chips', 0) for r in r1) > 0 and tot(r1) < tot(r0))
chk('the chip is a roll per Elite cleared (p 0.5 -> about half)', 0.3 < (lambda R: sum(r.get('chips', 0) for r in R) / max(1, sum(r['elites'] for r in R)))(CP.Bank(300, chip_p=0.5).cell(2, 0, 0, 0, 'plan')) < 0.7)
# 10 stationing
c = camp(M5L); c.ops[0].rank = 2; c.ops[1].rank = 1; c.schem = 40
for s in ('t1_a', 't1_b'): c.city.owned[s] = 'OK'
c.station()
chk('station: the lower-Rank of two operatives is posted (Safehouse 20 paid once) and is not available to run', c.station_op is c.ops[1] and c.schem == 20 and c.station_op not in c.avail() and c.station_site in ('t1_a', 't1_b'))
cc = RD.City(); base_g = cc.deck().count(('D', 'GUARD')); base_h = cc.healthy(); cc.stations = 1
chk('station card: a stationed operative adds one D GUARD to the raid deck (a healthy card)', cc.deck().count(('D', 'GUARD')) == base_g + 1 and cc.healthy() == base_h + 1)


def fake_raid(c, **kw):
    base = dict(tier='HOLDS', breached=False, city_lost=False, clean=False, clean_sch=0, heat=0, ghost=0, home_hits=0, taken=[], home_dmg=0, down=[])
    base.update(kw); c.city.raid = lambda *a: base


r0_ = c.ops[1].rank; fake_raid(c, clean=True, clean_sch=8); c.raid()
chk('clean defense: the stationed operative gains +1 Rank and is released', c.ops[1].rank == r0_ + 1 and c.station_op is None and c.rank_station == 1)
c.station_op = c.ops[1]; c.station_site = 't1_a'; fake_raid(c, taken=['t1_a']); c.raid()
chk('their Site TAKEN: wounded (sits out the next netrun only)', c.ops[1].wounded and c.station_op is None and c.wounds == 1)
av = c.avail(); c.netrun('netrun', 1, 't1_c')
chk('...the wounded operative did not run and is fit again after that netrun', c.ops[1] not in av and not c.ops[1].wounded)
c.station_op = c.ops[1]; c.ops[0].wounded = True; c.next_job()
chk('no runner left: the stationed operative is recalled early (counted)', c.recalls == 1 and c.station_op is None)
# 11 COOL
c = camp(M5L); c.hs.heat = 80; c.schem = 100; c.city.home = 50; c.hq()
chk('COOL at Heat >= 75: -7 Heat for 25, then 30 for the next (Heat 80 -> 73 stops the loop at < 75)', c.cool_n == 1 and c.schem == 75 and c.hs.heat == 73)
c = camp(M5L); c.hs.heat = 90; c.schem = 100; c.city.home = 50; c.hq()
chk('COOL repeats while Heat >= 75 and Schematics allow (25 then 30)', c.cool_n == 3 and c.schem == 10 and c.hs.heat == 69)
c = camp(M5L); c.hs.heat = 70; c.schem = 100; c.city.home = 50; c.hq()
chk('COOL not bought below Heat 75', c.cool_n == 0 and c.schem == 100)
c = camp(dict(M5L, cool_reserve=50)); c.hs.heat = 80; c.schem = 60; c.city.home = 50; c.hq()
chk('COOL reserve policy keeps Schematics for home repair', c.cool_n == 0)
# 7b clean Schematics scale (lever)
chk('clean_mult scales the clean-defense Schematics (M5 lever, default 1.0)', (lambda a, b: a['clean_sch'] * 2 == b['clean_sch'] and a['clean_sch'] > 0)(empty_raid(dict(clean_rule='sites')), empty_raid(dict(clean_rule='sites', clean_mult=2.0))))
# 12 seeded replay of the M5 campaign
bank = CP.Bank(60, chip_p=0.5); CP.CFG['PLAN'] = (4, 3, 2)
bp = {0: 0.7255, 1: 0.5659, 2: 0.4465}
a = CP.Camp(77, 'plan', bank, dict(M5L), bp).play(); b = CP.Camp(77, 'plan', bank, dict(M5L), bp).play()
chk('seeded M5 campaign (all rules) replays identically', a == b)
for n, ok in log: print(('PASS ' if ok else 'FAIL ') + n)
print('M5 SELFTEST', 'PASS' if not bad else 'FAIL %s' % bad)
