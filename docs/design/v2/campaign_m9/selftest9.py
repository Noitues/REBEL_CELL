"""M9 selftest: selftest8 (M8 .. M3) still passes, the M9 code with no M9 lever replays M8 exactly, and one check per new rule:
(1) home gate, (2) the guaranteed draw and weighted stars, (3) rank-up choice, the 2-beam station card, refits, wounds,
(4) SPREAD spends DOSEs only, one jack-out point, Hold folded into SET (combat preview == result: t/selftest_m9c.txt), (5) node effects;
preview == result is asserted inside every raid (raid.py City.raid); seeded replay under every lever. python selftest9.py [--skip8]"""
import sys, os, json, subprocess, random
sys.dont_write_bytecode = True
os.environ['M8_T3'] = 'h12'
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
log = []; bad = []


def chk(n, ok):
    log.append((n, ok))
    if not ok: bad.append(n)


env = dict(os.environ, TEMP='D:/rc_tmp/tmp', TMP='D:/rc_tmp/tmp')
if '--skip8' not in sys.argv:
    r = subprocess.run([sys.executable, os.path.join(HERE, 'selftest8.py')], capture_output=True, text=True, cwd=HERE, timeout=5400, env=env)
    open(os.path.join(HERE, 'selftest8.txt'), 'w').write(r.stdout + r.stderr[-2000:])
    chk('selftest8.py (M8 .. M3) still passes on the M9 code', 'M8 SELFTEST PASS' in r.stdout and r.returncode == 0)
import raid as RD, campaign as CP, m7run as R7, mk9
# (0) M9 code, no M9 lever == M8 code
r = subprocess.run([sys.executable, os.path.join(HERE, 'replay9.py'), 'D:/rc_tmp/combat_concepts/D4_M8', '60'], capture_output=True, text=True, timeout=1800, env=env)
r9 = subprocess.run([sys.executable, os.path.join(HERE, 'replay9.py'), HERE, '60'], capture_output=True, text=True, timeout=1800, env=env)
chk('(0) no M9 lever: 60 campaigns x 3 modes replay the M8 code exactly (%s chars)' % len(r.stdout), r.stdout.strip() != '' and r.stdout == r9.stdout)
L = RD.Line
# (1) home gate
own = {'t1_a': 'OK', 't1_b': 'OK', 't2_breach': 'OK'}
rt = L('ROUTE', 'c', 'N')
chk('(1) an unguarded ROUTE through no owned Site hits home', RD.resolve(own, [rt], {}, False, 10)[1:] == (10, 1))
chk('(1) a gate of its type guards home (type rule)', RD.resolve(own, [rt], {}, False, 10, frozenset({'N'}))[1:] == (0, 0))
chk('(1) a gate of another type does not', RD.resolve(own, [rt], {}, False, 10, frozenset({'D'}))[1:] == (10, 1))
c = RD.City(dict(home_gate='type')); c.owned = dict(own)
kn = [L('ROUTE', 'b', 'D')]; ca = [L('ROUTE', 'a', 'N'), L('ROUTE', 'c', 'E'), L('ROUTE', 'd', 'D')]
tg = c.targets(kn, ca)
chk('(1) gate placements: the last owned Site before home on each ROUTE, any type (t1_b x D/N/E offered)', all(('t1_b', x) in tg for x in 'DNE') and ('t1_a', 'E') in tg)
chk('(1) gates_of: an E sentry on t1_a (last owned before home on ROUTE a) gates E', c.gates_of({'t1_a': 'E'}, kn, ca) == frozenset({'E'}))
cl = RD.City(dict(home_gate='line')); cl.owned = dict(own)
chk('(1) line rule: the sentry gates only the ROUTE it stands last on, when the types match', cl.gates_of({'t1_a': 'E'}, kn, ca) == frozenset() and cl.gates_of({'t1_a': 'N'}, kn, ca) == frozenset({('a', 'N')}))
c0 = RD.City({}); c0.owned = dict(own)
chk('(1) no lever: only the first owned Site of each line is a placement (t2_breach D for ROUTE b; t1_b, its last owned Site, is not)', ('t2_breach', 'D') in c0.targets(kn, ca) and not any(x[0] == 't1_b' for x in c0.targets(kn, ca)))
# (2) guaranteed draw
c = RD.City(dict(fall='F2', clean_rule='le2', home_noinf=True, deal_next=True)); c.owned = {'t1_a': 'OK'}
c.camp_cards = [('E', 'SHIFT'), ('N', 'JAM')]; c.next_hand = [('E', 'SHIFT'), ('N', 'JAM')]
okh = True
for sd in range(40):
    cc = RD.City(c.lever); cc.owned = dict(c.owned); cc.camp_cards = list(c.camp_cards); cc.next_hand = list(c.next_hand)
    rr = cc.raid(random.Random(sd), 2, 30)
    h = rr['hand']; okh &= len(h) == 5 and h[0] == ('E', 'SHIFT') and h[1] == ('N', 'JAM') and cc.next_hand == []
chk('(2) cards won since the last raid are in the next hand (40 raids), the hand stays 5, then the list clears', okh)
cs = [CP.Camp(50000 + i, 'plan', CP.Bank(200, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2), dict(R7.M5, **mk9.Y['lever_set'], **mk9.C2), {0: .6, 1: .38, 2: .22}).play() for i in range(30)]
chk('(2) weighted stars pay defense cards (%.2f per campaign) and every dealt card is a won one' % (sum(x['star_cards'] for x in cs) / 30), sum(x['star_cards'] for x in cs) > 0 and all(x['dealt'] <= x['ncards'] for x in cs))
# (3) station card, refit, rank choice, wounds
lines = [L('STREET', 'a', 'D'), L('STREET', 'a', 'N'), L('STREET', 'a', 'E')]
own = {'t1_a': 'OK'}
st1 = RD.resolve(own, lines, {'t1_a': 'D'}, False, 10)[0]; st2 = RD.resolve(own, lines, {'t1_a': 'D'}, False, 10, (), 't1_a')[0]
chk('(3) a GUARD shields its Site for 1 beam (hit by the 3rd line), the upgraded card for 2 (not hit)', st1['t1_a'] == 'DOWN' and st2['t1_a'] == 'OK')
b = CP.Bank(50, m7=True, capbase=2)
pl0 = b.scaled(1, 0, 0); pl2 = b.scaled(1, 0, 2)
chk('(3) two refits scale every pool by REFIT_F^2', all(abs(pl2[k][i] - pl0[k][i] * CP.CFG['REFIT_F'] ** 2) < 1e-9 for k in pl0 for i in range(len(pl0[k]))))
bg = CP.Bank(50, m7=True, capbase=2, good=True); pg = bg.scaled(1, 0, 0)
chk('(2) good pools = greedy x GOOD_F per node', all(abs(pg[k][i] - pl0[k][i] * CP.CFG['GOOD_F'][k]) < 1e-9 for k in pl0 for i in range(len(pl0[k]))))
cp = CP.Camp(1, 'plan', b, dict(rank_choice='role')); o = CP.Op(9)
cp.rank_up(o, 'run'); cp.rank_up(o, 'post'); cp.rank_up(o, 'run'); cp.rank_up(o, 'run')
chk('(3) role policy: Rank 1 no choice, Rank 2 on post -> station card, Rank 3 running -> refit, Rank 4 no choice', o.rank == 4 and o.g2 and o.refits == 1 and o.sockets == 0 and cp.picks == {'socket': 0, 'refit': 1, 'station': 1})
cp = CP.Camp(1, 'plan', b, dict(rank_choice='refit')); o = CP.Op(9)
for _ in range(3): cp.rank_up(o, 'run')
chk('(3) refit policy: 2 refits at Ranks 2 / 3', o.refits == 2 and o.sockets == 0)
lev3 = dict(R7.M5, **mk9.Y['lever_set'], **mk9.C3)
cs3 = [CP.Camp(50000 + i, 'plan', CP.Bank(200, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2), lev3, {0: .6, 1: .38, 2: .22}).play() for i in range(60)]
chk('(3) wounds fire under the fall rule (%.2f per campaign; post Site left DOWN %.2f)' % (sum(x['wounds'] for x in cs3) / 60, sum(x['wound_down'] for x in cs3) / 60), sum(x['wounds'] for x in cs3) > 0)
# (4) SPREAD, jack out
okS = True
for sd in range(30):
    for so in (False, True):
        cc = RD.City(dict(fall='F2', clean_rule='le2', spread_dose_only=so)); cc.owned = {'t1_a': 'OK', 't1_b': 'OK'}; cc.lost_since = 3; cc.doses = 0; inf0 = cc.infected
        rr = cc.raid(random.Random(sd), 3, 30)
        if so: okS &= rr['log']['spread'] == 0
        else: okS &= rr['log']['spread'] == 1
chk('(4) SPREAD adds no INFECTED when it only spends DOSEs (and adds 1 without the lever)', okS)
import m1_core as C
CP.CFG['JACK'] = (0, 9); recs = CP.Bank(300, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2).cell(1, 0, 0, 0, 'plan'); CP.CFG['JACK'] = (9, 9)
chk('(4) one jack-out point: no run leaves at the layer-4 Rack (%d left at layer 6)' % sum(1 for x in recs if x['exit_at'] == 'L6'), all(x['exit_at'] != 'K' for x in recs) and any(x['exit_at'] == 'L6' for x in recs))
cmb = open(os.path.join(HERE, 't', 'selftest_m9c.txt')).read() if os.path.exists(os.path.join(HERE, 't', 'selftest_m9c.txt')) else ''
chk('(4) Hold folded into SET: combat selftest with the Hold-less deck passes (preview == result, set 0 offered, seeded replay)', 'M9C PASS' in cmb)
# (5) node effects
c = RD.City(dict(fr_sentry=True)); c.owned = {'t1_c': 'TAKEN'}; c.reclaim('t1_c'); t = c.fr['t1_c']
lines = [L('STREET', 'c', t)]
se, g, d, px = c.eff({}, [], [], [])
chk('(5) a reclaimed Firewall Relay is a fixed sentry of its type: blocks the first beam at its Site', RD.resolve(c.owned, lines, se, False, 10)[0]['t1_c'] == 'OK')
c.owned['t1_c'] = 'DOWN'; se, g, d, px = c.eff({}, [], [], [])
chk('(5) a DOWN Firewall Relay has no effect', 't1_c' not in se)
c = RD.City(dict(fall='F2', safe_hand=True)); c.owned = {'t1_a': 'OK'}; c.stations = 1
chk('(5) a Safehouse keeps its station card in hand (30 raids)', all(RD.City.raid(c, random.Random(sd), 2, 30)['hand'][0] == RD.STATION_CARD for sd in range(30)))
chk('(5) a Proxy Relay on the ROUTE takes 1 off the home hit', RD.resolve({'t1_c': 'OK'}, [L('ROUTE', 'c', 'D')], {}, False, 10, (), None, frozenset({'t1_c'}))[1] == 9)
# replay
lev = dict(R7.M5, **mk9.Y['lever_set'], **mk9.all_lev())
a = [CP.Camp(70000 + i, m, CP.Bank(150, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2, good=(m == 'good')), dict(lev), {0: .6, 1: .38, 2: .22}).play() for i in range(15) for m in ('plan', 'good')]
bb = [CP.Camp(70000 + i, m, CP.Bank(150, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2, good=(m == 'good')), dict(lev), {0: .6, 1: .38, 2: .22}).play() for i in range(15) for m in ('plan', 'good')]
chk('(r) seeded replay with every M9 lever: 30 campaigns identical (preview == result asserted in each raid)', json.dumps(a, sort_keys=True, default=str) == json.dumps(bb, sort_keys=True, default=str))
print('\n'.join('%s %s' % ('ok  ' if ok else 'FAIL', n) for n, ok in log))
print('M9 SELFTEST PASS (%d checks)' % len(log) if not bad else 'M9 SELFTEST FAIL: %s' % bad)
