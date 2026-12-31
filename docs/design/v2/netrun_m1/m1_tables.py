"""M1 tables (markdown) from task1.json, task2.json, heat.json, and the lookahead-2 tier pools. python m1_tables.py > tables.md"""
import json, glob, math, statistics as stt
import m1_core as C
T1 = json.load(open('task1.json')); T2 = json.load(open('task2.json')); H = json.load(open('heat.json'))
out = []
w = out.append


def se(v): return stt.pstdev(v) / math.sqrt(len(v)) if len(v) > 1 else 0.0


w('## Task 1: GDD 2.10 table under E12 (adopted rule; jack out at HP < 9 after the layer-4 Rack and after layer 6; REST 9; planners cannot see unrevealed sectors)\n')
w('| Tier (policy) | Router (mean; no / with Adjuster) | Elite | Final Rack | Band (Router) | Survival / clear, no jack out | Survival / clear, WITH jack out |')
w('|---|---|---|---|---|---|---|')
BAND = dict(look='4-10 %', greedy='8-15 %', novice='12-25 %')
for pol in ('look', 'greedy', 'novice'):
    d = T1[pol]; p = d['pct']; pl = C.pools_for(pol)
    band = BAND[pol]; lo, hi = [float(x) for x in band.replace(' %', '').split('-')]
    ok = 'ok' if lo <= d['normal'] <= hi else ('miss: below' if d['normal'] < lo else 'miss: above')
    w('| %s | %.1f %% (%.1f / %.1f) | %.1f %% | %.1f %% | %s %s | %.1f %% / %.1f %% (CI %s) | %.1f %% / %.1f %% (CI %s / %s) |' % (
        C.NAME[pol], d['normal'], p['N-'], p['N'], p['E'], p['R'], band, ok, d['nojack']['survive'], d['nojack']['clear'], '%g-%g' % tuple(d['nojack']['ci_surv']),
        d['jack']['survive'], d['jack']['clear'], '%g-%g' % tuple(d['jack']['ci_surv']), '%g-%g' % tuple(d['jack']['ci_clear'])))
w('\nPool sizes (unique fight seeds): ' + '; '.join('%s: %s' % (C.NAME[p], T1[p]['n']) for p in T1))
w('\nStandard error of the pool means (% of run HP 30): ' + '; '.join('%s: %s' % (C.NAME[p], ', '.join('%s %.1f' % (k, 100 * se(v) / 30) for k, v in C.pools_for(p).items() if k != 'K')) for p in T1))
w('\nWith jack out: leavers (share of runs) and what they would have done, deaths by node (counts of 1000 runs):\n')
w('| policy | leave at layer-4 Rack | leave at layer 6 | leavers who would have cleared | deaths R/E/K/F (no jack) | deaths R/E/K/F (jack) | fights per run |')
w('|---|---|---|---|---|---|---|')
for pol in ('look', 'greedy', 'novice'):
    a = T1[pol]['nojack']; b = T1[pol]['jack']; dn = a['deaths']; dj = b['deaths']
    w('| %s | %.1f %% | %.1f %% | %s %% | %d/%d/%d/%d | %d/%d/%d/%d | %.2f |' % (C.NAME[pol], b['leave_K'], b['leave_L6'], b['ghost_clear'], dn['R'], dn['E'], dn['K'], dn['F'], dj['R'], dj['E'], dj['K'], dj['F'], a['fights']))
w('\nChance to die at the final Rack by HP on arrival (share of Rack pool fights with loss >= HP): ' + '; '.join('%s: ' % C.NAME[p] + ', '.join('%s HP %d %%' % (hp, v) for hp, v in T1[p]['die_at'].items()) for p in T1))

w('\n## Task 2: tier table under E12 (greedy, generated maps, REST 9, no jack out unless stated)\n')
w('| Tier / build | greedy pips per normal fight (% of run HP 30) | Step vs previous tier | vs T1 | Elite pips | Final Rack pips | Survival (CI) | Survival with jack out / clear | pool n (N, N-, E, R) |')
w('|---|---|---|---|---|---|---|---|---|')
prev = None; base = T2['T1 start']['normal']
for label, d in T2.items():
    step = '' if label == 'T1 start' else ('x%.2f' % (d['normal'] / prev) if label.endswith('start') else '')
    if label.endswith('start'): prev = d['normal']
    n = d['n']
    w('| %s | %.2f (%.1f %%) | %s | x%.2f | %.2f | %.2f | %.1f %% (%g-%g) | %.1f %% / %.1f %% | %d, %d, %d, %d |' % (label, d['normal'], d['normal_pct'], step, d['normal'] / base, d['E'], d['R'], d['nojack']['survive'],
                                                                                                            d['nojack']['ci_surv'][0], d['nojack']['ci_surv'][1], d['jack']['survive'], d['jack']['clear'], n['N'], n['N-'], n['E'], n['R']))
# lookahead-2 tier pools
TP = {}
for fn in glob.glob('t/pools/l*.jsonl'):
    for l in open(fn):
        x = json.loads(l); TP.setdefault((x['tag'], x['node']), {})[x['seed']] = x['lost']
rows = [('T2 start', 'ls2t2', 'ls2t2'), ('T3 start', 'ls3t3', 'ls3t3'), ('T4 start', 'ls4t4', 'ls4t4'), ('T2 veteran', 'lv2t2', 'lv2t2'), ('T3 veteran', 'lv3t3', 'lv3t3'), ('T4 veteran', 'lv4t4', 'lv4t4')]
w('\nLookahead-2 normal fight at tier (Routers only; T1 = %.2f pips, %.1f %%, n %d / %d):\n' % (T1['look']['normal'] * 0.3, T1['look']['normal'], len(C.pools_for('look')['N']), len(C.pools_for('look')['N-'])))
w('| Tier / build | pips per normal fight (% of run HP 30) | no Adjuster / with | x T1 | n (N-, N) |')
w('|---|---|---|---|---|')
for label, tag, _ in rows:
    a = TP.get((tag, 'N')); b = TP.get((tag, 'N-'))
    if not a or not b: w('| %s | not run | | | |' % label); continue
    A = list(a.values()); B = list(b.values()); m = (A and stt.mean(A) / 3 + 2 * stt.mean(B) / 3)
    w('| %s | %.2f (%.1f %%) | %.2f / %.2f | x%.2f | %d, %d |' % (label, m, 100 * m / 30, stt.mean(B), stt.mean(A), m / (T1['look']['normal'] * 0.3), len(B), len(A)))

w('\n## Task 3: campaign Heat budget (okay play; fixed slots = 24 or 8 netrun attempts; quota = attempts until 24 or 8 clears)\n')


def row(key):
    r = H[key]; f = r['first']
    def fs(L): return '%s (%s-%s; %d %%)' % (f[str(L)]['median'], f[str(L)]['p10'], f[str(L)]['p90'], f[str(L)]['share']) if f[str(L)]['median'] is not None else 'never'
    return '| %.1f (%d-%d) | %.1f (%d-%d) | %s | %s | %s | %.1f (cad %.1f / major %.1f / retal %.1f) | %.1f | %.1f | %.1f |' % (
        r['final'][0], r['final'][1], r['final'][2], r['peak'][0], r['peak'][1], r['peak'][2], fs(50), fs(75), fs(100), r['raids'], r['raids_by']['cadence'], r['raids_by']['major'], r['raids_by']['retaliation'], r['deaths'], r['jacks'], r['attempts'])


LN = {'baseline': 'baseline (GDD 11.4)', 'a_final_rack_only': '(a) only the final Rack adds Rack Heat', 'b_clean_minus5': '(b) clean defense -5 instead of +5', 'c_both': '(c) both',
      'ice5_baseline': 'ICE 5 baseline (gain +10 %, one -5 objective Site fewer)', 'ice5_c_both': 'ICE 5 + (c)'}
for mode in ('fixed', 'quota'):
    for mname in ('fast 8-run', 'average 24-run'):
        w('\n### %s, %s\n' % (mname, 'fixed slots' if mode == 'fixed' else 'quota'))
        w('| Variant | Final Heat mean (p10-p90) | Peak (p10-p90) | Run first at 50: median (p10-p90; % of campaigns) | at 75 | at 100 | Raids queued | Deaths | Jack outs | Attempts |')
        w('|---|---|---|---|---|---|---|---|---|---|')
        for ln, lt in LN.items():
            w('| ' + lt + ' ' + row('%s|%s|%s' % (mname, ln, mode)))
for mname in ('fast 8-run', 'average 24-run'):
    w('\n### Heat by run, %s (fixed slots; mean (p10-p90), after the netrun and its raid)\n' % mname)
    ks = ['baseline', 'a_final_rack_only', 'b_clean_minus5', 'c_both']
    w('| run | ' + ' | '.join(LN[k] for k in ks) + ' |'); w('|---|' + '---|' * len(ks))
    n = len(H['%s|baseline|fixed' % mname]['byrun'])
    for i in range(n):
        w('| %d | ' % (i + 1) + ' | '.join('%.0f (%d-%d)' % tuple(H['%s|%s|fixed' % (mname, k)]['byrun'][i]) for k in ks) + ' |')
print('\n'.join(out))
