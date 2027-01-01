"""M10 selftest: selftest9 (full chain: M9 .. M3) still passes on the M10 code; the M10 code with every M10 lever off replays the M9 code (D4_M9) exactly
on the M9 pick (4 modes); one check per new rule; seeded replay under every lever. preview == result stays asserted inside every raid (raid.py City.raid),
and with reveals the planner's preview is the played result. python selftest10.py [--skip9]"""
import sys, os, json, subprocess, random, copy
sys.dont_write_bytecode = True
os.environ['M8_T3'] = 'h12'
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
log = []; bad = []


def chk(n, ok):
    log.append((n, ok)); print(('ok   ' if ok else 'FAIL ') + n, flush=True)
    if not ok: bad.append(n)


env = dict(os.environ, TEMP='D:/rc_tmp/tmp', TMP='D:/rc_tmp/tmp')
if '--skip9' not in sys.argv:
    r = subprocess.run([sys.executable, os.path.join(HERE, 'selftest9.py')], capture_output=True, text=True, cwd=HERE, timeout=7000, env=env)
    open(os.path.join(HERE, 'selftest9.txt'), 'w').write(r.stdout + r.stderr[-2000:])
    chk('selftest9.py full chain (M9 .. M3, not --skip8) still passes on the M10 code', 'M9 SELFTEST PASS' in r.stdout and r.returncode == 0)
# (0) every M10 lever off == the M9 code
r9 = subprocess.run([sys.executable, os.path.join(HERE, 'replay10.py'), 'D:/rc_tmp/combat_concepts/D4_M9', '40'], capture_output=True, text=True, timeout=3000, env=env)
r10 = subprocess.run([sys.executable, os.path.join(HERE, 'replay10.py'), HERE, '40'], capture_output=True, text=True, timeout=3000, env=env)
chk('(0) no M10 lever: the M9 pick, 40 campaigns x 4 modes, replays the M9 code exactly (%d chars)' % len(r9.stdout), r9.stdout.strip() != '' and r9.stdout == r10.stdout)
import raid as RD, campaign as CP, m7run as R7, m10run as R10, h
import m1_core as C
P = R10.PICK
LEV = dict(R7.M5); LEV.update(P['lever_set'])
CFG = dict(R7.BASE_CFG); CFG.update(P['cfg'])
CP.CFG.update({k: (tuple(v) if k in ('PLAN', 'JACK', 'STAR_W') else ({int(a): b for a, b in v.items()} if k in ('RACK_SCH', 'RACK_H') else v)) for k, v in CFG.items()})
CFG0 = copy.deepcopy(CP.CFG)
BP = {int(k): v for k, v in P['bp'].items()}
L = RD.Line


def city(lev, n=6):
    c = RD.City(dict(LEV, **lev)); c.owned = {s: 'OK' for s in sorted(RD.SITES) if RD.TIER[s] == 1 and s[0] == 't'}
    return c


# (RD9) reveals
okx = True; worse = 0; tot_r = 0.0; tot_u = 0.0
for sd in range(60):
    c = city({}); rng = random.Random(sd); known, cands, a, hunter = c.draw_lines(rng, 5 + sd % 3, 60)
    deck = c.deck(); rng.shuffle(deck); hand = deck[:5]; dmg = 20; f2 = True; wd = RD.W_DOWN
    c._a = a; c._hunter = hunter; opt = c.plan(hand, known, cands, dmg)
    ev = c.ev(opt, known, cands, dmg); real = c.cost9(c.res(opt, known, cands, a, hunter, dmg, hand), opt, c.heat_of(opt), f2, wd)
    st1 = [c.ev(o, known, cands, dmg) for o in c.options(hand, known, cands, 1)]
    okx &= abs(ev - real) < 1e-9 and ev <= min(st1) + 1e-9
    c._a = None; c._hunter = None; ou = c.plan(hand, known, cands, dmg)
    ru = c.cost9(c.res(ou, known, cands, a, hunter, dmg, hand), ou, c.heat_of(ou), f2, wd)
    worse += real > ru + 1e-9; tot_r += real; tot_u += ru
chk('(RD9) 2 reveals (sealed A, then the hunter): the planner\'s preview equals the played cost and beats every stage-1 option (60 draws)', okx)
chk('(RD9) revealed plans cost less on the same draws (mean %.2f vs %.2f; worse on %d of 60, the staged search)' % (tot_r / 60, tot_u / 60, worse), tot_r < tot_u)
cp = CP.Camp(1, 'plan', CP.Bank(30, m7=True, capbase=2), dict(LEV, reveal='flawEK'), BP)
won = [('R', 'N', 0, 30), ('E', 'E', 1, 30), ('E', 'E', 3, 27), ('K', 'K', 0.5, 24), ('F', 'R', 2, 20)]
cp.m10_run(dict(k_won=True), won); a1 = cp.rev_bank
cp2 = CP.Camp(1, 'plan', CP.Bank(30, m7=True, capbase=2), dict(LEV, reveal='flaw'), BP); cp2.m10_run(dict(k_won=False), won)
cp3 = CP.Camp(1, 'plan', CP.Bank(30, m7=True, capbase=2), dict(LEV, rack_reveal=True), BP); cp3.m10_run(dict(k_won=True), won)
chk('(RD9) flawless counting: flawEK counts Elite / Rack fights at <= 1 pip (2), flaw any fight (3); (CP7) a layer-4 Rack won adds one reveal', a1 == 2 and cp2.rev_bank == 3 and cp3.rev_bank == 1)
cs = [CP.Camp(50000 + i, m, CP.Bank(150, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2, good=(m == 'good')), dict(LEV, reveal='star'), BP).play() for i in range(10) for m in ('plan', 'good')]
chk('(RD9) star reveals: never above the cap, spent at every raid (%.2f reveals per raid)' % (sum(c['m10']['reveals'] for c in cs) / sum(c['raids'] for c in cs)),
    all(c['m10']['reveals'] <= 2 * c['raids'] and c['m10']['rev2_raids'] <= c['m10']['rev_raids'] <= c['raids'] for c in cs) and sum(c['m10']['stars'] for c in cs) > 0)
# (RD4) CITY LOST at a fixed INFECTED count
okc = True
for inf, lost in ((2, False), (3, True), (4, True)):
    c = city(dict(city_lost_n=3)); c.infected = inf; c.doses = 9; c.home = 50
    rr = c.raid(random.Random(3), 1, 10)          # the first raid: no SPREAD, so INFECTED never falls inside it
    okc &= rr['city_lost'] == (c.infected >= 3) and (rr['city_lost'] or not lost)
c = city({}); c.infected = 3; rr = c.raid(random.Random(3), 1, 10)
chk('(RD4) CITY LOST when INFECTED held at the close >= 3, even with 9 DOSEs (the M9 rule does not fire at 3)', okc and not rr['city_lost'])
cp = CP.Camp(1, 'plan', CP.Bank(30, m7=True, capbase=2), dict(LEV, city_lost_n=3, clean_first=True), BP); cp.city.infected = 2; cp.city.home = 20; cp.schem = 25
cp.hq()
chk('(RD4) clean first: at INFECTED 2 of 3 the HQ step CLEANs before it patches home (INFECTED %d, home %d)' % (cp.city.infected, cp.city.home), cp.city.infected == 1 and cp.city.home == 35)
# (HT5) raid strength from Heat gained since the last raid
okh = True
for g, step in ((0, 0), (7, 1), (13, 2), (19, 3), (30, 4)):
    for mode in ('home', 'known', 'both'):
        c = city(dict(raid_gain=mode)); c.gain_step = sum(1 for x in CP.CFG['GAIN_CUTS'] if g >= x)
        rr = c.raid(random.Random(5), 6, 10)       # COOL band
        nk = sum(1 for k in rr['lines'] if True) - 2 - (0 if rr['resp'] == 'JAM' else 1)
        okh &= c.gain_step is None
        okh &= rr['dmg'] == (LEV['home_table'][step] if mode in ('home', 'both') else LEV['home_table'][0])
        okh &= nk == (RD.KNOWN[step] if mode in ('known', 'both') else 1)
chk('(HT5) gained 0 / 7 / 13 / 19 / 30 -> step 0-4 sets the home hit (home, both) and the known beams (known, both) at COOL; the step clears after the raid', okh)
cp = CP.Camp(1, 'plan', CP.Bank(30, m7=True, capbase=2), dict(LEV, raid_gain='home'), BP); cp.hs.gained = 20; cp.raid()
chk('(HT5) a raid queued at 20 Heat gained hits home for the step-3 value (%s)' % cp.m10['dmg'], cp.m10['dmg'] == [LEV['home_table'][3]] and cp.m10['gain'] == [20])
# (NR6) Core retaliation raid
cp = CP.Camp(1, 'plan', CP.Bank(30, m7=True, capbase=2), dict(LEV, core_retal=True), BP)
cp.core_pend = True; r0 = cp.raids; cp.close([], 0, False)
chk('(NR6) a failed breach queues a raid at once at the Core home hit (%s)' % cp.m10['dmg'], cp.raids == r0 + 1 and cp.m10['dmg'] == [CP.CFG['CORE_DMG']] and cp.m10['core_raids'] == 1 and cp.city.force_dmg is None)
cs = [CP.Camp(50000 + i, 'plan', CP.Bank(150, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2), dict(LEV, core_retal=True), {0: 0.0, 1: 0.0, 2: 0.0}).play() for i in range(15)]
CP.CFG['CORE_DMG'] = 50
c50 = [CP.Camp(50000 + i, 'plan', CP.Bank(150, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2), dict(LEV, core_retal=True), {0: 0.0, 1: 0.0, 2: 0.0}).play() for i in range(15)]
CP.CFG['CORE_DMG'] = 36
chk('(NR6) every breach failing: each failure is followed by a Core raid (%.2f per campaign); at a 36 hit no campaign is lost to one (%d: home is patched to 50 first), at 50 some are (%d)' % (
    sum(c['m10']['core_raids'] for c in cs) / 15, sum(c['m10']['core_loss'] for c in cs), sum(c['m10']['core_loss'] for c in c50)),
    all(c['m10']['core_raids'] >= 1 for c in cs if c['breach_rank'] is not None) and sum(c['m10']['core_loss'] for c in cs) == 0 and sum(c['m10']['core_loss'] for c in c50) > 0)
cs = [CP.Camp(50000 + i, 'plan', CP.Bank(150, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2), dict(LEV, core_retal='retry'), {0: 0.0, 1: 0.0, 2: 0.0}).play() for i in range(15)]
chk('(NR6) retry variant: only the failed retry queues the Core raid (%.2f Core raids per campaign, %.2f failed breaches)' % (sum(c['m10']['core_raids'] for c in cs) / 15, sum(c['deaths'] for c in cs) / 15),
    all(c['m10']['core_raids'] <= max(1, c['deaths']) // 2 + 1 for c in cs) and sum(c['m10']['core_raids'] for c in cs) > 0)
cp = CP.Camp(1, 'plan', CP.Bank(30, m7=True, capbase=2), dict(LEV, core_retal='retry'), {0: 0.0, 1: 0.0, 2: 0.0}); o = CP.Op(7); o.rank = 3; cp.ops = [o, CP.Op(8)]
cp.exploits = set(RD.EXPLOITS); cp._netrun('breach', 4, None); p1 = cp.m10['core_raids']; o2 = CP.Op(9); o2.rank = 3; cp.ops.append(o2); cp._netrun('breach', 4, None)
chk('(NR6) retry variant: the first failed breach queues no Core raid, the failed retry does (%d, %d)' % (p1, cp.m10['core_raids']), p1 == 0 and cp.m10['core_raids'] == 1)
# (CP7 / HT5 payoff) card AND chip; Elite Schematics
CP.CFG['BOTH'] = True; bk = CP.Bank(200, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2); recs = bk.cell(1, 0, 0, 0, 'hungry', 0, 0); CP.CFG['BOTH'] = False
chk('(CP7) BOTH: an Elite / layer-4 Rack offer gives the card and the chip (%d runs with both)' % sum(1 for x in recs if x.get('cards') and x.get('chips')), any(x.get('cards') and x.get('chips') for x in recs) and C.BOTH is False)
CP.CFG['ELITE_SCH'] = 4; CP.CFG['K_SCH'] = 6
cp = CP.Camp(1, 'hungry', CP.Bank(30, m7=True, capbase=2), dict(LEV), BP); s0 = cp.schem; cp.m10_run(dict(k_won=True), won)
CP.CFG['ELITE_SCH'] = 0; CP.CFG['K_SCH'] = 0
chk('(CP7) Elite Schematics: 2 Elites x 4 + a layer-4 Rack 6 = 14', cp.schem - s0 == 14)
# (HQ4) rank menu
CP.CFG['SOCKET_CHIP'] = True; bk = CP.Bank(300, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2); a0 = bk.cell(2, 0, 0, 0, 'plan', 0); a1 = bk.cell(2, 0, 0, 0, 'plan', 1); CP.CFG['SOCKET_CHIP'] = False
l0 = sum(f[2] for x in a0 for f in x['fights']) / sum(len(x['fights']) for x in a0); l1 = sum(f[2] for x in a1 for f in x['fights']) / sum(len(x['fights']) for x in a1)
chk('(HQ4) a socket that comes with a chip lowers per-fight loss (%.2f -> %.2f pips)' % (l0, l1), l1 < l0)
cp = CP.Camp(1, 'plan', CP.Bank(30, m7=True, capbase=2), dict(rank_choice='role2')); o = CP.Op(9); o2 = CP.Op(8)
cp.rank_up(o, 'run'); cp.rank_up(o, 'run'); cp.rank_up(o, 'run'); cp.rank_up(o2, 'run'); cp.rank_up(o2, 'post')
chk('(HQ4) role2: Rank 2 by running -> socket, Rank 3 by running -> refit, Rank 2 on post -> station card', o.sockets == 1 and o.refits == 1 and o2.g2 and cp.picks == {'socket': 1, 'refit': 1, 'station': 1})
c = city(dict(g2_gate=True)); c.post = 't1_a'
se, gt, dbl, px = c.eff({'t1_a': 'D'}, [], [], [('D', 'GUARD2')])
c2 = city({}); se2, gt2, _, _ = c2.eff({'t1_a': 'D'}, [], [], [('D', 'GUARD2')])
chk('(HQ4) g2_gate: the 2-beam station card on its post guards home against D ROUTEs wherever it stands', 'D' in gt and dbl == 't1_a' and 'D' not in gt2)
# (RD8) Safehouse wild card, Proxy Relay half
chk('(RD8) a wild guard covers any one type (and not two)', RD.City.fits((('t1_a', 'N'),), ['*']) and not RD.City.fits((('t1_a', 'N'), ('t1_b', 'E')), ['*']) and RD.City.fits((('t1_a', 'N'), ('t1_b', 'E')), ['*', 'E']))
cp = CP.Camp(1, 'plan', CP.Bank(30, m7=True, capbase=2), dict(LEV, safe_wild=True), BP); cp.ops.append(CP.Op(5)); cp.schem = 99; cp.city.owned = {'t1_a': 'OK'}; cp.station()
chk('(RD8) safe_wild: the posted operative\'s station card is wild', cp.city.station_card == ('*', 'GUARD'))
RD.PROXY_CUT[0] = 'half'; hd = RD.resolve({'t1_c': 'OK'}, [L('ROUTE', 'c', 'D')], {}, False, 36, (), None, frozenset({'t1_c'}))[1]; RD.PROXY_CUT[0] = None
hd0 = RD.resolve({'t1_c': 'OK'}, [L('ROUTE', 'c', 'D')], {}, False, 36, (), None, frozenset({'t1_c'}))[1]
chk('(RD8) proxy_cut half: a Proxy Relay on the ROUTE halves the home hit (36 -> %d; M9 rule %d)' % (hd, hd0), hd == 18 and hd0 == 35)
# (r) seeded replay under every lever
GROUPS = [dict(reveal='star'), dict(reveal='flawEK', rack_reveal=True), dict(city_lost_n=3, clean_first=True), dict(raid_gain='both'), dict(raid_gain='home_floor'),
          dict(core_retal=True), dict(core_retal='retry'), dict(rank_choice='role2', g2_gate=True), dict(safe_wild=True, proxy_cut='half'),
          dict(reveal='flawEK', rack_reveal=True, city_lost_n=4, raid_gain='home_floor', core_retal=True, g2_gate=True, rank_choice='role2', safe_wild=True, proxy_cut='half')]
okr = True
for gi, g in enumerate(GROUPS):
    cf = dict(BOTH=True, ELITE_SCH=4, K_SCH=6, SOCKET_CHIP=True, CORE_DMG=50) if gi >= 7 else {}
    outs = []
    for rep in range(2):
        CP.CFG.clear(); CP.CFG.update(copy.deepcopy(CFG0)); CP.CFG.update(cf)
        outs.append(json.dumps([CP.Camp(70000 + i, m, CP.Bank(120, chip_p=1.0, kchip_p=1.0, m7=True, capbase=2, good=(m == 'good')), dict(LEV, **g), BP).play()
                                for i in range(6) for m in ('careful', 'hungry', 'good')], sort_keys=True, default=str))
    okr &= outs[0] == outs[1]
CP.CFG.clear(); CP.CFG.update(copy.deepcopy(CFG0))
chk('(r) seeded replay under each of the %d M10 lever groups (incl. all together): 18 campaigns x 2 identical (preview == result asserted in each raid)' % len(GROUPS), okr)
print('M10 SELFTEST PASS (%d checks)' % len(log) if not bad else 'M10 SELFTEST FAIL: %s' % bad)
