"""M7 selftest: the M6 selftest (and through it M5 / M4 / M3) still passes, plus one check per M7 rule:
the Trigger reach rule (combat subprocess), (a) chip-or-card at Elite / layer-4 Rack wins, (b) a home hit adds no INFECTED, (c) Rank at the highest open tier
and the Rank 2 / 3 sockets, (d) the new pools load and replay; and the M7 runner with no M7 lever reproduces the M6 runner."""
import sys, subprocess, os, random, json
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import raid as RD, campaign as CP, m2_heat as H, m1_core as C, m2_core as M
log = []; bad = []


def chk(n, ok):
    log.append((n, ok))
    if not ok: bad.append(n)


env = dict(os.environ, TEMP='D:/rc_tmp/tmp', TMP='D:/rc_tmp/tmp')
r = subprocess.run([sys.executable, os.path.join(HERE, 'selftest6.py')], capture_output=True, text=True, cwd=HERE, timeout=3000, env=env)
open(os.path.join(HERE, 'selftest6.txt'), 'w').write(r.stdout + r.stderr[-2000:])
chk('selftest6.py (M6, M5, M4, M3) still passes', 'M6 SELFTEST PASS' in r.stdout and r.returncode == 0)
e2 = dict(env, E_E12='trig2,set', E_TADJ='1', E_HIDE='1', E_NODEN='0,0,10,2,3,0'); e2.pop('E_T2EX', None)
r = subprocess.run([sys.executable, os.path.join(HERE, 't', 'selftest_m7.py')], capture_output=True, text=True, cwd=os.path.join(HERE, 't'), timeout=1800, env=e2)
open(os.path.join(HERE, 't', 'selftest_m7.txt'), 'w').write(r.stdout + r.stderr[-2000:])
first = r.stdout.strip().splitlines()[0][:200] if r.stdout.strip() else 'no output'
chk('Trigger reach (combat sim): ring +1 only while the Adjuster is on the board, preview == resolve, seeded replay [%s]' % first, 'M7 COMBAT SELFTEST PASS' in r.stdout)
M6L = dict(home_table=[5, 10, 13, 25, 25], clean_rule='le2', inf_hand_cap=2, no_deploy_jamb=True, no_patrol=True, breach_t3=True, station=True, cool=True, fall='F2')
M7L = dict(M6L, home_noinf=True, rank_top=True, rank_sockets=True, pick='mix')
CP.CFG['PLAN'] = (4, 3, 2)


class FB:
    def __init__(s, rec): s.rec = rec; s.calls = []
    def draw(s, *a): s.calls.append(a); return s.rec
    def pools(s, t, b): return {'N-': [1]}


def camp(lever, rec, rk=0):
    c = CP.Camp(1, 'plan', FB(rec), dict(lever)); c.ops[0].rank = rk; c.ops[1].rank = rk; c.hs = H.HeatState(99, 99); return c


CLEAR = dict(elites=1, k_won=False, died=False, extracted=False, fights=[('R', 'N', 1, 30)] * 4 + [('E', 'E', 1, 26)])
# (b) home hit
for noinf in (False, True):
    cc = RD.City(dict(M6L, kit=0, home_noinf=noinf)); seen = 0; good = True
    for i in range(80):
        cc.home = 50; cc.infected = 0; cc.owned = {'t1_a': 'OK'}; cc.lost_since = 0
        res = cc.raid(random.Random(300 + i), 1, 10, cc.lever)
        if res['home_hits'] and not res['nt'] and not res['fell']:
            seen += 1; good = good and cc.infected == (0 if noinf else 1)
    chk('(b) a home hit adds %s INFECTED (home_noinf=%s; %d raids with a home hit and no Site lost)' % ('no' if noinf else 'one', noinf, seen), seen > 0 and good)
# (a) chip-or-card
c = camp(M7L, dict(CLEAR, cards=1)); chk('(a) mix: 2 D GUARDs in the standing deck -> the run takes 1 card', c.ncard_for() == 1)
c.city.camp_cards.append(CP.DGUARD); chk('(a) mix: 3 D GUARDs -> chips only', c.ncard_for() == 0)
c = camp(M7L, dict(CLEAR, cards=1)); c.city.add_asset = lambda rng: False; h0 = c.city.healthy() - c.city.doses; d0 = len(c.city.deck()) - c.city.doses; c.netrun('netrun', 1, 't1_a')
chk('(a) a card won at an Elite joins the defense deck for the campaign (deck +1, healthy +1, a D GUARD)', c.city.camp_cards == [CP.DGUARD] and c.city.healthy() - c.city.doses == h0 + 1 and len(c.city.deck()) - c.city.doses == d0 + 1 and c.ncards == 1)
c = camp(M7L, CLEAR); c.city.camp_cards = [CP.DGUARD]
chk('(a) card kind auto: D GUARD below 3, then the rarer of N JAM / E SHIFT (start deck: 1 JAM, 2 SHIFT -> JAM)', c.card_kind() == ('N', 'JAM'))
chk('(a) pick card / chip: always / never', camp(dict(M7L, pick='card'), CLEAR).ncard_for() == 9 and camp(dict(M7L, pick='chip'), CLEAR).ncard_for() == 0)
bA = CP.Bank(300, chip_p=1.0, kchip_p=1.0); RA = bA.cell(1, 0, 0, 0, 'hungry'); RB = bA.cell(1, 0, 0, 0, 'hungry', 0, 9); RC = bA.cell(1, 0, 0, 0, 'hungry', 0, 1)
nA = sum(r.get('chips', 0) for r in RA)
chk('(a) compose: card-only turns every chip offer into a card (chips %d -> %d, cards %d)' % (nA, sum(r.get('chips', 0) for r in RB), sum(r.get('cards', 0) for r in RB)),
    sum(r.get('chips', 0) for r in RB) == 0 and sum(r.get('cards', 0) for r in RB) > 0)
chk('(a) compose: ncard 1 = at most one card per run', all(r.get('cards', 0) <= 1 for r in RC) and sum(r.get('cards', 0) for r in RC) > 0)
tot = lambda R: sum(sum(f[2] for f in r['fights']) for r in R) / max(1, sum(len(r['fights']) for r in R))
chk('(a) cards instead of chips cost HP in the run (%.3f > %.3f per fight)' % (tot(RB), tot(RA)), tot(RB) > tot(RA))
# (c) Rank
c = camp(M7L, CLEAR, rk=1); c.netrun('netrun', 1, 't1_a')
chk('(c) a T1 clear by a Rank 1 operative (highest open tier T2) gives no Rank', all(o.rank == 1 for o in c.ops) and c.rank_low == 1)
c = camp(M7L, CLEAR, rk=1); c.city.claim('t1_a'); c.netrun('netrun', 2, 't2_intel')
chk('(c) a T2 clear by a Rank 1 operative gives +1 Rank', sorted(o.rank for o in c.ops) == [1, 2])
c = camp(M6L, CLEAR, rk=1); c.netrun('netrun', 1, 't1_a'); chk('(c) M6 rule (lever off): any completed netrun gives +1 Rank', sorted(o.rank for o in c.ops) == [1, 2])
c = camp(M7L, CLEAR, rk=0); c.netrun('netrun', 1, 't1_a'); chk('(c) a T1 clear by a Rank 0 operative gives +1 Rank', sorted(o.rank for o in c.ops) == [0, 1])
for rk, want in ((1, 0), (2, 1), (3, 2), (5, 2)):
    c = camp(M7L, CLEAR, rk=rk); c.city.claim('t1_a'); c.city.claim('t2_intel'); c.netrun('netrun', 2 if rk < 3 else 3, 't2_breach' if rk < 3 else 't3_core')
    got = c.bank.calls[-1][6] if len(c.bank.calls[-1]) > 6 else None
    chk('(c) Rank %d operative launches with %d socket chips (got %s)' % (rk, want, got), got == want)
bS = CP.Bank(300, chip_p=1.0, kchip_p=1.0); R0 = bS.cell(2, 0, 0, 0, 'plan'); R2 = bS.cell(2, 0, 0, 0, 'plan', 2, 0)
chk('(c) 2 sockets scale the first fight of every run by CHIP_F^2 (%.3f), same draws' % (CP.CHIP_F[2] ** 2),
    all(abs(R2[i]['fights'][0][2] - R0[i]['fights'][0][2] * CP.CHIP_F[2] ** 2) < 1e-9 for i in range(50) if R0[i]['fights'] and R2[i]['fights']))
# (d) pools
bm = CP.Bank(50, m7=True)
for tb in ((1, 0), (1, 1), (1, 2), (2, 0), (3, 0), (3, 1), (3, 2), (2, 1)):
    try: pl = bm.pools(*tb); ok = all(len(v) >= 20 for v in pl.values()); dsc = {k: len(v) for k, v in pl.items()}
    except KeyError as e: ok = False; dsc = 'missing %s' % (e,)
    chk('(d) m7 pools load tier %d Bug %d (%s)' % (tb[0], tb[1], dsc), ok)
nm = M.ALL.get(('a1', 'greedy', 'N-'), {}); om = M.ALL[('m1', 'greedy', 'N-')]
chk('(d) N- (no Adjuster) is unchanged by the rule: the new sim replays the old pool seed for seed (%d seeds)' % len(nm), len(nm) >= 10 and all(nm[s] == om[s] for s in nm))
na = M.ALL.get(('a1', 'greedy', 'N'), {}); oa = M.ALL[('m1', 'greedy', 'N')]
nd_ = sum(1 for s in na if na[s] != oa.get(s))
chk('(d) the new rule changes Router-with-Adjuster fights (%d of %d seeds differ)' % (nd_, len(na)), nd_ > 0)
# seeded replay of a whole M7 campaign
bank = CP.Bank(60, chip_p=1.0, kchip_p=1.0, m7=True); bp = {0: 0.9, 1: 0.8, 2: 0.7}
a = CP.Camp(77, 'hungry', bank, dict(M7L), bp).play(); b = CP.Camp(77, 'hungry', bank, dict(M7L), bp).play()
chk('seeded M7 campaign (all M7 rules) replays identically', a == b)
# M7 runner with no M7 lever == M6 runner (same config, same seeds)
cfg = [dict(name='ST_base', lever_set=dict(fall='F2', clean_rule='le2'), cfg={'PLAN': [4, 3, 2], 'RACK_SCH': {'1': 12, '2': 20, '3': 33, '4': 58}, 'COOL_AMT': 10, 'CYC_KEEP': 0.5}, kchip_p=1.0, modes=['plan'])]
fn = os.path.join(HERE, 'st_base.json'); fo = os.path.join(HERE, 'st_base_out.json')
json.dump(cfg, open(fn, 'w'))
subprocess.run([sys.executable, 'D:/rc_tmp/combat_concepts/D4_M6/m6run.py', fn, '200'], capture_output=True, text=True, cwd='D:/rc_tmp/combat_concepts/D4_M6', timeout=900, env=env)
o6 = json.load(open(fo))
subprocess.run([sys.executable, os.path.join(HERE, 'm7run.py'), fn, '200', '1'], capture_output=True, text=True, cwd=HERE, timeout=900, env=env)
o7 = json.load(open(fo))
a6 = o6['ST_base']['plan']; a7 = o7['ST_base']['plan']
chk('M7 runner with the M7 levers off reproduces the M6 runner (200 campaigns: loss %s / %s, att %s / %s)' % (a6['loss'], a7['loss'], a6['att'], a7['att']), all(a7[k] == v for k, v in a6.items()))
for n, ok in log: print(('PASS ' if ok else 'FAIL ') + n)
print('M7 SELFTEST', 'PASS' if not bad else 'FAIL %s' % bad)
