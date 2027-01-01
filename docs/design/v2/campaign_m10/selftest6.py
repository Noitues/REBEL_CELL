"""M6 selftest: the M5 selftest (and through it M3 / M4) still passes, plus one check per rule added in M6."""
import sys, subprocess, os, random
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import raid as RD, campaign as CP, m2_heat as H, m1_core as C
log = []; bad = []


def chk(n, ok):
    log.append((n, ok))
    if not ok: bad.append(n)


r = subprocess.run([sys.executable, os.path.join(HERE, 'selftest5.py')], capture_output=True, text=True, cwd=HERE, timeout=1800)
chk('selftest5.py (M5, M4, M3) still passes', 'M5 SELFTEST PASS' in r.stdout and r.returncode == 0)
CP.CFG['PLAN'] = (4, 3, 2)
M6L = dict(home_table=[5, 10, 13, 25, 25], clean_rule='le2', inf_hand_cap=2, no_deploy_jamb=True, no_patrol=True, breach_t3=True, station=True, cool=True, fall='F2')
F2 = dict(fall='F2')

# 1 F2 close: a hit Site stays DOWN (the M5 close would drop it to TAKEN)
st = {'t1_a': 'OK'}; ln = [RD.Line('STREET', 'a', 'D')]
s2, hd, hh = RD.resolve(st, ln, {}, False, 5)
o_old, nt_old, _ = RD.close_state(st, s2, {}); o_new, nt_new, dn_new = RD.close_state(st, s2, {}, True)
chk('F2 close: a hit Site ends the raid DOWN, not TAKEN (M5 close made it TAKEN)', s2['t1_a'] == 'DOWN' and o_new['t1_a'] == 'DOWN' and not nt_new and dn_new == ['t1_a'] and o_old['t1_a'] == 'TAKEN')
# 2 F2: a DOWN Site hit again in a raid falls at once
s3, _, _ = RD.resolve({'t1_a': 'DOWN'}, ln, {}, False, 5)
chk('F2: a DOWN Site hit by a line falls to TAKEN at once', s3['t1_a'] == 'TAKEN')
# 3 sentries still block under F2
s4, _, _ = RD.resolve({'t1_a': 'OK'}, ln, {'t1_a': 'D'}, False, 5)
chk('F2: a sentry of the line type still blocks the line (Site stays OK)', s4['t1_a'] == 'OK')
# 4 F2: a Site still DOWN at the next raid's start falls (INFECTED +1, asset lost); a repaired one does not
cc = RD.City(dict(F2, kit=0)); cc.claim('t1_a'); cc.claim('t1_b'); cc.owned['t1_a'] = 'DOWN'; cc.assets['t1_a'] = ('D', 'GUARD'); i0 = cc.infected
res = cc.raid(random.Random(5), 3, 0, cc.lever)
chk('F2: a Site DOWN at the next raid start falls at that start (TAKEN, INFECTED +1, asset lost)', cc.owned['t1_a'] == 'TAKEN' and 't1_a' in res['fell'] and 't1_a' in res['taken'] and cc.infected >= i0 + 1 and 't1_a' not in cc.assets)
cc = RD.City(dict(F2, kit=0)); cc.claim('t1_a')
res = cc.raid(random.Random(5), 3, 0, cc.lever)
chk('F2: a repaired (OK) Site does not fall at the start', not res['fell'])
# 5 F2 raid: preview == result (City.raid asserts it); nothing is TAKEN by the close
cc = RD.City(dict(M6L, kit=0))
for s in ('t1_a', 't1_b', 't1_c', 't1_d'): cc.claim(s)
res = cc.raid(random.Random(11), 1, 30, cc.lever)
chk('F2 raid: the close takes nothing (a Site is hit once per raid); preview == result held (asserted inside City.raid)', not res['nt'] and all(v in ('OK', 'DOWN') for v in cc.owned.values()))
# 6 clean rule le2 over 40 seeded raids
ok = True; seen = set()
for i in range(40):
    c2 = RD.City(dict(M6L, kit=0))
    for s in ('t1_a', 't1_b', 't1_c', 't1_d', 't1_e', 't1_f'): c2.claim(s)
    r2 = c2.raid(random.Random(100 + i), 1, 60, c2.lever); seen.add(len(r2['down']))
    ok = ok and (r2['clean'] == (len(r2['down']) <= 2 and not r2['nt']))
chk('clean (le2): no Site TAKEN and at most 2 newly DOWN, over 40 seeded raids (down counts seen %s)' % sorted(seen), ok and len(seen) > 2)


# 7 mended clean pays only after HQ mends; expires at the next raid
def camp(lever=None, rk=3):
    class FB:
        def draw(s, *a): return dict(elites=0, k_won=False, died=False, extracted=False, fights=[('R', 'N', 1, 30)] * 5)
        def pools(s, t, b): return {'N-': [1]}
    c = CP.Camp(1, 'plan', FB(), dict(lever or {})); c.ops[0].rank = rk; c.ops[1].rank = rk; c.hs = H.HeatState(99, 99); return c


def fake_raid(c, **kw):
    base = dict(tier='HOLDS', breached=False, city_lost=False, clean=False, clean_sch=0, clean_val=8, heat=0, ghost=0, home_hits=0, taken=[], nt=[], fell=[], down=[], home_dmg=0, tight=False)
    base.update(kw); c.city.raid = lambda *a: base


M = dict(M6L, clean_rule='mended')
c = camp(M); c.city.owned['t1_a'] = 'DOWN'; c.hs.heat = 30; c.schem = 0; c.city.home = 50
fake_raid(c, down=['t1_a']); c.raid(); c.hq()
chk('mended clean: not paid while the Site is still DOWN (no Schematics to mend)', c.cleans == 0 and c.pend is not None)
h0 = c.hs.heat; c.schem = 15; c.hq()
chk('mended clean: paid when HQ has mended the Site (repair 15, then +8 Schematics and -5 Heat)', c.cleans == 1 and c.schem == 8 and c.hs.heat == h0 - 5 and c.pend is None)
c = camp(M); c.city.owned['t1_a'] = 'DOWN'; fake_raid(c, down=['t1_a']); c.raid(); fake_raid(c, down=[]); c.cleans0 = c.cleans; c.raid()
chk('mended clean: the pending bonus expires at the next raid start', c.pend is None and c.cleans == c.cleans0 == 0)
# 8 HQ order: home, then repair DOWN Sites, then CLEAN, then COOL; repairs are counted
c = camp(M6L); c.hs.heat = 80; c.city.home = 40; c.city.owned['t1_a'] = 'DOWN'; c.city.infected = 1; c.schem = 40; c.hq()
chk('HQ order: home 10, repair the DOWN Site 15, CLEAN 10, COOL only with the rest (5 < 25)', c.city.home == 50 and c.city.owned['t1_a'] == 'OK' and c.repairs == 1 and c.city.infected == 0 and c.schem == 5 and c.cool_n == 0)
# 9 camp raid: a stationed operative on a Site that falls is wounded; sites_lost / fell counted
c = camp(M6L); c.ops[1].rank = 1; c.station_op = c.ops[1]; c.station_site = 't1_a'; fake_raid(c, taken=['t1_a'], fell=['t1_a']); c.raid()
chk('a stationed operative on a Site that falls at the raid start is wounded; sites_lost and fell are counted', c.ops[1].wounded and c.sites_lost == 1 and c.fell == 1)
# 10 layer-4 Rack reward
b1 = CP.Bank(300, chip_p=0.0, kchip_p=1.0); b0 = CP.Bank(300); b5 = CP.Bank(300, kchip_p=0.5)
R1 = b1.cell(3, 0, 0, 0, 'hungry'); R0 = b0.cell(3, 0, 0, 0, 'hungry'); R5 = b5.cell(3, 0, 0, 0, 'hungry')
kw = lambda R: sum(1 for r in R if r['k_won']); kc = lambda R: sum(r.get('kchips', 0) for r in R)
chk('K reward p 1.0: every layer-4 Rack capture gives exactly one chip (%d chips / %d captures)' % (kc(R1), kw(R1)), kw(R1) > 0 and kc(R1) == kw(R1))
chk('K reward p 0: no chip, and the bank replays the M5 record for record', kc(R0) == 0 and R0 == CP.Bank(300).cell(3, 0, 0, 0, 'hungry'))
chk('K reward p 0.5: about half the captures give a chip (%d / %d)' % (kc(R5), kw(R5)), 0.3 < kc(R5) / max(1, kw(R5)) < 0.7)
tot = lambda R: sum(sum(f[2] for f in r['fights']) for r in R) / max(1, sum(len(r['fights']) for r in R))
chk('K chip lowers the mean HP lost per fight (%.2f < %.2f)' % (tot(R1), tot(R0)), tot(R1) < tot(R0))
# 11 COOL price levers (cfg)
s0 = dict(CP.CFG)
try:
    CP.CFG.update(COOL_BASE=20, COOL_STEP=0, COOL_AMT=7)
    c = camp(M6L); c.hs.heat = 90; c.schem = 100; c.city.home = 50; c.hq()
    chk('COOL flat 20: -7 Heat for 20 each (Heat 90 -> 83 -> 76 -> 69: 3 buys, 60 Schematics)', c.cool_n == 3 and c.cool_spent == 60 and c.hs.heat == 69)
    CP.CFG.update(COOL_BASE=25, COOL_STEP=5, COOL_AMT=10)
    c = camp(M6L); c.hs.heat = 90; c.schem = 100; c.city.home = 50; c.hq()
    chk('COOL -10 for 25 + 5 per buy: Heat 90 -> 80 -> 70 (2 buys, 25 + 30 = 55)', c.cool_n == 2 and c.cool_spent == 55 and c.hs.heat == 70)
finally:
    CP.CFG.clear(); CP.CFG.update(s0)
# 12 the breach waits on Rank (counted)
c = camp(M6L, rk=1); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}; c.claimed = {1: 4, 2: 3, 3: 2}; c.next_job()
chk('rank_wait counts a job picked while only the Rank blocks the breach', c.rank_wait == 1)
c = camp(M6L, rk=3); c.exploits = {'t2_intel', 't2_breach', 't2_virus'}; c.claimed = {1: 4, 2: 3, 3: 2}; c.next_job()
chk('...and does not count when Rank 3 is held', c.rank_wait == 0)
# 13 seeded replay of the whole M6 campaign
bank = CP.Bank(60, chip_p=0.5, kchip_p=0.5); bp = {0: 0.7255, 1: 0.5659, 2: 0.4465}
a = CP.Camp(77, 'hungry', bank, dict(M6L), bp).play(); b = CP.Camp(77, 'hungry', bank, dict(M6L), bp).play()
chk('seeded M6 campaign (F2, le2 clean, K chip) replays identically', a == b)
for n, ok in log: print(('PASS ' if ok else 'FAIL ') + n)
print('M6 SELFTEST', 'PASS' if not bad else 'FAIL %s' % bad)
