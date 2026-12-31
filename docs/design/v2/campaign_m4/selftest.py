"""M3 selftest: each raid / campaign rule fires in the model; preview == result; seeded replays (campaign, raid, new fight pools vs the old ones)."""
import sys
sys.dont_write_bytecode = True
import json, glob, random, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import raid as RD
log = []; bad = []


def chk(n, ok):
    log.append((n, ok))
    if not ok: bad.append(n)


L = RD.Line
own = {'t3_d': 'OK', 't2_d': 'OK', 't1_d': 'OK'}
st, hd, hh = RD.resolve(own, [L('ROUTE', 'd', 'D')], {'t2_d': 'D'}, False, 13)
chk('sentry of the line type blocks it (t3 hit before it, t1 / home untouched)', st['t3_d'] == 'DOWN' and st['t1_d'] == 'OK' and hd == 0)
st, hd, hh = RD.resolve(own, [L('ROUTE', 'd', 'D'), L('ROUTE', 'd', 'N')], {'t2_d': 'D'}, False, 13)
chk('a blocking sentry shields its Site from the next beam', st['t2_d'] == 'OK' and st['t1_d'] == 'DOWN' and hh == 1)
st, hd, hh = RD.resolve(own, [L('ROUTE', 'd', 'N')], {'t2_d': 'D'}, False, 13)
chk('a sentry of another type does not block', st['t2_d'] == 'DOWN' and hd == 13)
st, hd, hh = RD.resolve(own, [L('ROUTE', 'd', 'N'), L('ROUTE', 'd', 'E'), L('ROUTE', 'e', 'D')], {}, False, 13)
chk('a Site is hit at most once per raid; home is hit once per raid', st['t2_d'] == 'DOWN' and hh == 1 and hd == 13)
st, hd, hh = RD.resolve({'t1_d': 'DOWN'}, [L('STREET', 'd', 'N')], {}, False, 13)
chk('DOWN -> TAKEN on a hit; a STREET never hits home', st['t1_d'] == 'TAKEN' and hd == 0)
st, hd, hh = RD.resolve({}, [L('ROUTE', 'a', 'D')], {}, True, 43)
chk('the ghost blocks the home hit', hd == 0 and hh == 0)
out, nt, nd = RD.close_state({'t1_a': 'OK', 't1_b': 'OK'}, {'t1_a': 'DOWN', 't1_b': 'DOWN'}, {'t1_b': 'N'})
chk('fall rule: DOWN with no sentry falls, a sentried DOWN Site stays DOWN', out['t1_a'] == 'TAKEN' and out['t1_b'] == 'DOWN' and nt == ['t1_a'])
chk('band table: known beams 1/1/1/2/3, home hit 5/10/13/29/43', [RD.KNOWN[RD.band(h)] for h in (0, 30, 60, 80, 100)] == [1, 1, 1, 2, 3]
    and [RD.HOME_DMG[RD.band(h)] for h in (0, 30, 60, 80, 100)] == [5, 10, 13, 29, 43])
c = RD.City(); r = random.Random(3)
for s in ('t1_a', 't2_intel', 't1_b'): c.claim(s)
for h in (0, 60, 80, 100):
    kn, cands, a, hun = c.draw_lines(r, 1, h)
    chk('early raid known beams are ROUTEs, count by band (Heat %d)' % h, all(k.kind == 'ROUTE' for k in kn) and len(kn) == RD.KNOWN[RD.band(h)])
kn, cands, a, hun = c.draw_lines(r, 5, 80)
chk('after raid 4 the known beams are STREETs aimed at the most-owned spoke', all(k.kind == 'STREET' for k in kn) and kn[0].spoke == 'a')
chk('3 sealed candidates, distinct types, through the most owned spokes first', len(cands) == 3 and len({x.type for x in cands}) == 3 and cands[0].spoke == 'a')
c2 = RD.City()
for i in range(12): c2.add_asset(random.Random(i))
c2.infected = 3; deck = c2.deck()
c2.doses = 2; c2.lost_since = 2; c2.claim('t1_c'); res = c2.raid(random.Random(5), 2, 80)
chk('hand is 5 at HUNTED (no Heat growth)', len(res['hand']) == 5)
chk('SPREAD: 2 Sites lost -> +1 INFECTED, cancelled by a DOSE, then a DOSE removes one', res['log']['spread'] == 0 and res['log']['doses_spent'] == 2)
c3 = RD.City(); c3.infected = 9
res = c3.raid(random.Random(1), 1, 0)
chk('CITY LOST when INFECTED outnumber healthy cards (8 start)', res['city_lost'])
c4 = RD.City(); c4.infected = 8; c4.doses = 1
chk('DOSEs count as healthy for CITY LOST', c4.infected <= c4.healthy())
# preview == result over many raids (raid() asserts it) and seeded raid replay
ok = True
for sd in range(300):
    def one():
        cc = RD.City(); rr = random.Random(sd)
        for s in RD.SITES:
            if rr.random() < 0.4: cc.claim(s)
        for i in range(rr.randrange(6)): cc.add_asset(rr)
        return cc.raid(rr, 1 + sd % 7, (sd * 7) % 101)
    a1 = one(); a2 = one()
    ok = ok and a1 == a2
chk('preview == result in 300 raids (assert inside raid()); seeded raid replays identically', ok)
# campaign rules
import campaign as CP, m2_heat as H


class FakeBank:
    def __init__(s, rec): s.rec = rec

    def draw(s, *a): return s.rec

    def pools(s, tier, bug): return {'N-': [1]}


rec = dict(elites=2, k_visited=False, k_won=False, f_cleared=True, died=False, extracted=False, fights=[('R', 'N', 1, 30)] * 5)
cp = CP.Camp(1, 'plan', FakeBank(rec)); cp.hs = H.HeatState(99, 99); cp.netrun('netrun', 1, 't1_a')
chk('Elite +2 Heat each, final Rack T1 +2', cp.hs.heat == 2 * 2 + 2)
cp = CP.Camp(1, 'plan', FakeBank(dict(rec, died=True, elites=0))); cp.hs = H.HeatState(99, 99); n0 = len(cp.ops); cp.ops[0].rank = 1; cp.netrun('netrun', 2, 't2_intel')
chk('death: +10 + tier Heat and the operative is lost (recruit refills when Schematics allow)', cp.hs.heat == 12 and cp.deaths == 1)
cp = CP.Camp(1, 'plan', FakeBank(rec)); cp.ops[0].rank = 1; cp.netrun('netrun', 2, 't2_intel')
chk('Exploit taken: +5 Heat and held', 't2_intel' in cp.exploits and cp.hs.heat == 4 + 3 + 5)
cp = CP.Camp(1, 'plan', FakeBank(dict(rec, elites=0))); cp.hs = H.HeatState(99, 99)
for i in range(4): cp.netrun('netrun', 1, ['t1_a', 't1_b', 't1_c', 't1_d'][i])
chk('a DOSE card after every 4th closed netrun', cp.city.doses >= 1)
cp = CP.Camp(1, 'plan', FakeBank(dict(rec, elites=0))); cp.hs.heat = 40; cp.city.claim('t1_a'); s0 = cp.schem
cp.city.raid = lambda *a: dict(tier='HOLDS', breached=False, city_lost=False, clean=True, clean_sch=8, heat=0, ghost=0, home_hits=0, taken=[])
cp.raid(); chk('clean defense: -5 Heat and the band Schematics', cp.hs.heat == 35 and cp.schem == s0 + 8)
cp = CP.Camp(1, 'plan', FakeBank(dict(rec, elites=0))); cp.city.infected = 2; cp.schem = 25; cp.city.home = 50; cp.hq()
chk('CLEAN at HQ: -1 INFECTED for 10 Schematics', cp.city.infected == 0 and cp.schem == 5)
cp = CP.Camp(1, 'plan', FakeBank(dict(rec, elites=0))); cp.city.home = 20; cp.schem = 12; cp.hq()
chk('patch home: 1 Schematic per point', cp.city.home == 32 and cp.schem == 0)
bank = CP.Bank(60)
a = CP.Camp(77, 'plan', bank).play(); b = CP.Camp(77, 'plan', bank).play()
chk('seeded campaign replays identically', a == b)
# new fight pools replay the old ones seed for seed (same rule env)
old = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M1/pools/*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M2/t/pools/*.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        old[(x['tag'], x['policy'], x['node'], x['seed'])] = x['lost']
pairs = {'c1g': 'm1', 'c1n': 'm1', 'c1l': ('gap_ch', 'fx')}
nm = 0; nbad = 0
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M3/t/pools/*.jsonl'):
    for line in open(fn):
        x = json.loads(line); t = pairs.get(x['tag'])
        if not t: continue
        for ot in (t if isinstance(t, tuple) else (t,)):
            k = (ot, x['policy'], x['node'], x['seed'])
            if k in old:
                nm += 1; nbad += old[k] != x['lost']; break
chk('new challenge pools replay the old pools seed for seed (%d fights compared, %d differ)' % (nm, nbad), nm > 100 and nbad == 0)
for n, ok in log: print(('PASS ' if ok else 'FAIL ') + n)
print('SELFTEST', 'PASS' if not bad else 'FAIL %s' % bad)
