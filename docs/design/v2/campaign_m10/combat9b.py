"""M9 change 4 combat checks (E12 + TADJ sim): (a) Hold folded into SET (pool nh1 = T1 deck without Hold) vs a1 (with Hold), paired seeds;
netrun survival through the M1 composer with jack out at both points (9, 9) and at layer 6 only (0, 9).
(b) one Trigger reach rule (ring +1 while the Adjuster is on the board): Elite / Rack under it (a1) vs the E12b exemption (m1: E, K, R always ring +1),
the share of Adjuster-killed fights (the climax then has ring +2 reach only), and the T4 breach Core with (whx) / without (wh) the Rack exemption.
python combat9.py -> combat9b.json"""
import sys, os, json, glob, statistics as stt
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import m2_core as M, m1_core as C
P = M.ALL; REC = {}
for fn in glob.glob(HERE + '/t/pools/*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M7/t/pools/a1.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        P.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']; REC[(x['tag'], x['node'], x['seed'])] = x
out = {}


def paired(a, b, nd):
    da = P[(a, 'greedy', nd)]; db = P[(b, 'greedy', nd)]; s = sorted(set(da) & set(db))
    ma = stt.mean(da[x] for x in s); mb = stt.mean(db[x] for x in s)
    d = [db[x] - da[x] for x in s]; se = stt.stdev(d) / len(d) ** 0.5
    return dict(n=len(s), a=round(ma, 2), b=round(mb, 2), ratio=round(mb / ma, 3), diff=round(mb - ma, 2), se=round(se, 2))


for nd in ('N', 'N-', 'E', 'R'): out['hold_' + nd] = paired('a1', 'nh1', nd); out['nudge_' + nd] = paired('a1', 'nn1', nd); out['nh_vs_nn_' + nd] = paired('nn1', 'nh1', nd)
spec_a = {'N': 'a1', 'N-': 'm1', 'E': 'a1', 'K': 'a1:E', 'R': 'a1'}
spec_n = {'N': 'nh1', 'N-': 'nh1', 'E': 'nh1', 'K': 'nh1:E', 'R': 'nh1'}
for nm, sp in (('with_hold', spec_a), ('no_hold', spec_n), ('hold_to_nudge', {k: v.replace('nh1', 'nn1') for k, v in spec_n.items()})):
    pl = C.pools_for('greedy', sp, P)
    for jn, j in (('jack_4_6', (9, 9)), ('jack_6', (0, 9)), ('no_jack', None)):
        R = C.runs('greedy', pl, j, 3000, 1)
        s = C.summ(R); out['surv_%s_%s' % (nm, jn)] = dict(survive=s['survive'], clear=s['clear'], extract=s['extract'], leave_K=s['leave_K'], leave_L6=s['leave_L6'])
# novice jack-out lift (one point vs two), m1 novice pools (E12b rule)
pl = C.pools_for('novice', None)
for jn, j in (('jack_4_6', (9, 9)), ('jack_6', (0, 9)), ('no_jack', None)):
    s = C.summ(C.runs('novice', pl, j, 3000, 1)); out['novice_' + jn] = dict(survive=s['survive'], clear=s['clear'], leave_K=s['leave_K'], leave_L6=s['leave_L6'])
# (b) Trigger reach
for nd in ('E', 'R'): out['trig_onerule_vs_e12b_' + nd] = paired('m1', 'a1', nd)
for tag, nd in (('a1', 'E'), ('a1', 'R'), ('nh1', 'E'), ('nh1', 'R')):
    rs = [v for k, v in REC.items() if k[0] == tag and k[1] == nd]
    if rs: out['adjkill_%s_%s' % (tag, nd)] = dict(n=len(rs), adjkill=round(100 * sum(1 for r in rs if r.get('adjkill')) / len(rs), 1), trig=round(stt.mean(r.get('trig', 0) for r in rs), 2))
out['core_t4_onerule_vs_exempt'] = paired('wh_core0', 'whx_core0', 'R')
rs = [v for k, v in REC.items() if k[0] == 'whx_core0']
# breach with each Core pool
import breach8 as B
B.P.update({k: v for k, v in P.items() if k[0] in ('whx_core0',)}); B.PRE['whx'] = ('wh_b%d', 'whx_core0')
lad = B.ladder(6, 1)
out['breach_onerule'] = {k: B.surv(B.pools_for('wh', k), lad) for k in (0, 1, 2)}
out['breach_core_exempt'] = {k: B.surv(B.pools_for('whx', k), lad) for k in (0, 1, 2)}
json.dump(out, open(HERE + '/combat9b.json', 'w'), indent=1)
for k, v in out.items(): print(k, v)
