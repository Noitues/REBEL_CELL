"""M10 table: python tab10.py OUT.json [md] -> per config: loss careful / okay / hungry / good, the critic gaps, okay win runs, home hits, clean, CITY LOST,
breach share of losses, reveals (share of raids with >= 1, okay / good), DOSEs left, peak INFECTED, rank picks"""
import sys, json
sys.dont_write_bytecode = True
md = 'md' in sys.argv[2:]
R = {}
for fn in sys.argv[1].split(','): R.update(json.load(open(fn)))
H = ['config', 'careful', 'okay', 'hungry', 'good', 'ok-good', 'ok-car', 'hun-ok', 'runs ok', 'runs c/h', 'hh', 'clean', 'CITY LOST c/o/h/g', 'breach %', 'rev o/g', 'dose end', 'peak inf', 'picks s/r/st']
rows = []
for name, r in R.items():
    g = lambda m, k: r.get(m, {}).get(k)
    L = [g(m, 'loss') for m in ('careful', 'plan', 'hungry', 'good')]
    f = lambda x: '-' if x is None else ('%.1f' % x if isinstance(x, float) else str(x))
    d = lambda a, b: '-' if a is None or b is None else '%+.1f' % (a - b)
    p = r.get('plan', {})
    rows.append([name] + [f(x) for x in L] + [d(L[1], L[3]), d(L[1], L[0]), d(L[2], L[1]), f(p.get('win_runs')), '%s/%s' % (f(g('careful', 'win_runs')), f(g('hungry', 'win_runs'))),
                 f(p.get('home_hits_raid')), f(p.get('clean_rate')), '/'.join(f(g(m, 'city_lost')) for m in ('careful', 'plan', 'hungry', 'good')), f(p.get('breach_share')),
                 '%s/%s' % (f(p.get('rev_share')), f(g('good', 'rev_share'))), f(p.get('dose_end')), f(p.get('peak_inf')),
                 '%.2f/%.2f/%.2f' % (p.get('pick_socket', 0), p.get('pick_refit', 0), p.get('pick_station', 0))])
if md:
    print('| ' + ' | '.join(H) + ' |'); print('|' + '---|' * len(H))
    for x in rows: print('| ' + ' | '.join(x) + ' |')
else:
    for x in [H] + rows: print(' '.join(('%-20s' % v) if i == 0 else ('%-8s' % v) for i, v in enumerate(x)))
