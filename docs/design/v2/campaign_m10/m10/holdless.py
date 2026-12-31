"""M10: the GDD 2.10 / 11.5 per-fight tables without Hold. T1 greedy from the measured Hold-less pool nh1 (t/pools/nh1.jsonl, E12 + TADJ sim,
14-card deck minus Hold); T1 good and T2 / T3 from the M9 fold (with-Hold pools x POOL_MULT, the M9 assumption), plus netrun survival through
the M1 composer with the nh1 pools. Cross-check: the port's Godot bots, Hold-less T1 greedy: Router 6.8 %, Elite 14.6 %, Rack 26.0 % of run HP.
python m10/holdless.py -> m10/holdless.json"""
import sys, os, json, glob, statistics as stt
sys.dont_write_bytecode = True
os.environ['M8_T3'] = 'h12'
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, HERE)
import m2_core as M, m1_core as C, campaign as CP
P = dict(M.ALL)
for fn in glob.glob(HERE + '/t/pools/*.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        P.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']
HOLD = {'N': 0.791, 'N-': 0.854, 'E': 0.788, 'K': 0.788, 'R': 0.804}
GODOT = dict(router=6.8, elite=14.6, rack=26.0)
out = {}
pct = lambda v: round(100 * v / 30.0, 1)


def row(pl, adj=1 / 3, mult=None):
    m = {k: stt.mean(v) * (mult or {}).get(k, 1.0) for k, v in pl.items()}
    return dict(router=pct(adj * m['N'] + (1 - adj) * m['N-']), router_adj=pct(m['N']), router_noadj=pct(m['N-']), elite=pct(m['E']), rack=pct(m['R']))


nh = {sn: [P[('nh1', 'greedy', nd)][s] for s in sorted(P[('nh1', 'greedy', nd)])] for sn, nd in (('N', 'N'), ('N-', 'N-'), ('E', 'E'), ('R', 'R')) if ('nh1', 'greedy', nd) in P}
print('nh1 nodes', {k: len(v) for k, v in nh.items()})
if 'N-' not in nh: nh['N-'] = [x * HOLD['N-'] for x in C.pools_for('greedy', {'N-': 'm1'}, P)['N-']]      # no Hold-less N- pool: fold
out['T1_okay_nh1_measured'] = row(nh)
a1 = C.pools_for('greedy', CP.m7spec(1, 0), P)
out['T1_okay_with_hold_a1'] = row(a1)
out['T1_okay_fold_a1xPOOL_MULT'] = row(a1, mult=HOLD)
look = C.pools_for('look', {'N': 'gap_ch', 'N-': 'fx', 'E': 'fx', 'K': 'fx:E', 'R': 'fx'}, P)
out['T1_good_with_hold_look'] = row(look)
out['T1_good_fold'] = row(look, mult=HOLD)
out['T1_good_fold_GOOD_F'] = row(a1, mult={k: HOLD[k] * CP.CFG['GOOD_F'][k] for k in HOLD})
for t in (2, 3):
    pl = C.pools_for('greedy', CP.m7spec(t, 0), P)
    for reg, adj in ((0, 1 / 3), (1, 2 / 3), (2, 1.0)):
        out['T%d_okay_fold_adj%.2f' % (t, adj)] = row(pl, adj, HOLD)
out['godot_bots_T1_greedy_holdless'] = GODOT
d = {k: round(out['T1_okay_nh1_measured'][k] - GODOT[k], 1) for k in GODOT}; out['nh1_minus_godot'] = d
# netrun survival / clear, T1 okay, nh1 vs fold vs with-Hold (3000 generated maps)
for nm, pl in (('nh1', dict(nh, K=nh['E'])), ('fold', {k: [x * HOLD.get(k, 1) for x in v] for k, v in a1.items()}), ('with_hold', a1)):
    for jn, j in (('jack6', (0, 9)), ('nojack', None)):
        s = C.summ(C.runs('greedy', pl, j, 3000, 1)); out['surv_%s_%s' % (nm, jn)] = dict(survive=s['survive'], clear=s['clear'], died=s['died'])
json.dump(out, open(os.path.join(HERE, 'm10', 'holdless.json'), 'w'), indent=1)
for k, v in out.items(): print(k, v)
