"""M7 tasks 1, 2, 5 from the fight pools: python combat_report.py -> combat_report.json + text.
1 Router-with-Adjuster pips and netrun survival / clear with jack out (good / okay / novice): new rule (ring +1 while the Adjuster is on the board) vs E12b.
2 star-challenge thresholds and met rates (okay, good, novice). 5 T3 Bug cost (retuned T3: waves 2 units, width 5)."""
import sys, json, glob, statistics as stt, random
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M7')
import m2_core as M, m1_core as C
A = M.ALL
X = {}       # full lines (challenge fields)
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M7/t/pools/*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M3/t/pools/c1*.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        X.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x
out = {}
mean = lambda v: round(stt.mean(v), 3) if v else None
# ---------------- 1a: pips per fight, paired seeds
OLD = {'look': {'N': 'gap_ch', 'N-': 'fx', 'E': 'fx', 'R': 'fx'}, 'greedy': {'N': 'm1', 'N-': 'm1', 'E': 'm1', 'R': 'm1'}, 'novice': {'N': 'm1', 'N-': 'm1', 'E': 'm1', 'R': 'm1'}}
pips = {}
for pol in ('look', 'greedy', 'novice'):
    for nd in ('N', 'E', 'R', 'N-'):
        new = A.get(('a1', pol, nd), {}); old = A.get((OLD[pol][nd], pol, nd), {})
        ks = sorted(set(new) & set(old))
        if not ks: continue
        pips['%s|%s' % (pol, nd)] = dict(n=len(ks), old=mean([old[k] for k in ks]), new=mean([new[k] for k in ks]), same=sum(1 for k in ks if old[k] == new[k]),
                                         better=sum(1 for k in ks if new[k] < old[k]), worse=sum(1 for k in ks if new[k] > old[k]))
out['pips'] = pips
# ---------------- 1b: netrun survival / clear with jack out (third regime, Adjuster in 1 Router of 3, jack out at HP < 9 after the layer-4 Rack / layer 6)
def spec(pol, rule):
    if rule == 'old': s = dict(OLD[pol]); s['K'] = s['E'] + ':E'; return s
    return {'N': 'a1', 'N-': OLD[pol]['N-'], 'E': 'a1', 'K': 'a1:E', 'R': 'a1'}
surv = {}
for pol in ('look', 'greedy', 'novice'):
    for rule in ('old', 'new', 'old_paired'):
        sp = spec(pol, 'old' if rule != 'new' else 'new')
        try: pl = C.pools_for(pol, sp, A)
        except KeyError as e: surv['%s|%s' % (pol, rule)] = 'missing %s' % (e,); continue
        if rule == 'old_paired':        # the old pools cut to the seeds the new pools have (look pools are short)
            pl = {}
            for sn, t in sp.items():
                tag, _, nd = t.partition(':'); nd = nd or sn; d = A[(tag, pol, nd)]
                tn = spec(pol, 'new')[sn]; tg2, _, nd2 = tn.partition(':'); nd2 = nd2 or sn; d2 = A.get((tg2, pol, nd2), d)
                pl[sn] = [d[s] for s in sorted(d) if s in d2]
        R = C.runs(pol, pl, (9, 9), 4000, 1, ghost=False)
        s = C.summ(R); s['n'] = {k: len(v) for k, v in pl.items()}; s['mu'] = {k: round(stt.mean(v), 2) for k, v in pl.items()}
        surv['%s|%s' % (pol, rule)] = s
out['netrun'] = surv
# ---------------- 2: star challenges
def fights(pol, nd):
    if nd == 'N-': return list(X.get(('c1' + {'look': 'l', 'greedy': 'g', 'novice': 'n'}[pol], pol, 'N-'), {}).values())     # N- is unchanged by the rule: the M3 challenge pools
    return list(X.get(('a1', pol, nd), {}).values())
W = {'N': 1.0, 'N-': 2.0, 'E': 1.0, 'R': 1.0}         # about 3 Routers (1 in 3 with the Adjuster), 1 Elite, 1 Rack per netrun
def rate(pol, f, nodes=('N', 'N-', 'E', 'R')):
    num = 0.0; den = 0.0; per = {}
    for nd in nodes:
        L = fights(pol, nd)
        if not L: continue
        r = sum(1 for x in L if f(x)) / len(L); per[nd] = round(100 * r, 1); num += W[nd] * r; den += W[nd]
    return (round(100 * num / den, 1) if den else None), per
ch = {}
for pol in ('greedy', 'look', 'novice'):
    c = {}
    for n in range(0, 7): c['scrap<=%d' % n] = rate(pol, lambda x, n=n: x['win'] and x['broken'] <= n)
    for n in range(0, 7): c['clean<=%d' % n] = rate(pol, lambda x, n=n: x['win'] and x['lost'] <= n)
    for n in range(1, 9): c['trig>=%d' % n] = rate(pol, lambda x, n=n: x['win'] and x['interf'] >= n)
    for n in range(1, 11): c['adj>=%d' % n] = rate(pol, lambda x, n=n: x.get('adjdmg', 0) >= n, nodes=('N', 'E', 'R'))
    c['adjkill'] = rate(pol, lambda x: x['adjkill'], nodes=('N', 'E', 'R'))
    ch[pol] = c
out['challenges'] = ch
# ---------------- 5: T3 Bug cost (okay, jack out), new rule pools vs the old Bug-ratio scaling
t3 = {}
for b in (0, 1, 2):
    tg = 'asv3B' if b == 0 else 'asv3B_b%d' % b
    sp = {'N': tg, 'N-': 'sv3B' if b == 0 else tg, 'E': tg, 'K': tg + ':E', 'R': tg}
    try: pl = C.pools_for('greedy', sp, A)
    except KeyError as e: t3[b] = 'missing %s' % (e,); continue
    R = M.runs2('greedy', pl, (9, 9), 4000, 1, 1 / 3, 0.0, 'plan', 32); s = C.summ(R); s['mu'] = {k: round(stt.mean(v), 2) for k, v in pl.items()}; t3['new_b%d' % b] = s
    base = C.pools_for('greedy', M.spec_for('sv3B'), A); f = (1.0, 1.13, 1.33)[b]
    R = M.runs2('greedy', {k: [x * f for x in v] for k, v in base.items()}, (9, 9), 4000, 1, 1 / 3, 0.0, 'plan', 32); t3['old_ratio_b%d' % b] = C.summ(R)
out['t3bug'] = t3
json.dump(out, open('D:/rc_tmp/combat_concepts/D4_M7/combat_report.json', 'w'), indent=1)
for k, v in pips.items(): print('PIPS', k, v)
for k, v in surv.items(): print('NETRUN', k, v if isinstance(v, str) else {q: v[q] for q in ('survive', 'clear', 'extract', 'died', 'fights', 'mu', 'n')})
for pol, c in ch.items():
    for k, v in c.items(): print('CH', pol, k, v)
for k, v in t3.items(): print('T3', k, v if isinstance(v, str) else {q: v[q] for q in ('survive', 'clear', 'extract', 'died')}, v.get('mu') if isinstance(v, dict) else '')
