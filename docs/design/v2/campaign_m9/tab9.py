"""M9 table: python tab9.py OUT.json [md] -> per config x mode: loss (breached / city lost), win runs mean / median / min, raids, home hits per raid, clean rate, deaths, wounds, rank picks, Firewall Relays"""
import sys, json
sys.dont_write_bytecode = True
R = json.load(open(sys.argv[1])); md = len(sys.argv) > 2
H = ['config', 'mode', 'loss', 'B', 'C', 'runs', 'med', 'min', 'raids', 'hh/raid', 'clean', 'deaths', 'wounds', 'socket/refit/station', 'FR', 'held']
if md: print('| ' + ' | '.join(H) + ' |'); print('|' + '---|' * len(H))
order = ['careful', 'plan', 'hungry', 'good']
for name in R:
    for m in order:
        s = R[name].get(m)
        if not s: continue
        row = [name, m, s['loss'], s['breached'], s['city_lost'], s['win_runs'], s['win_med'], s['win_min'], s['raids'], s['home_hits_raid'], s['clean_rate'], s['deaths'], s['wounds'],
               '%.2f/%.2f/%.2f' % (s['pick_socket'], s['pick_refit'], s['pick_station']), s['nfr'], s['held_end']]
        print(('| ' + ' | '.join(str(x) for x in row) + ' |') if md else ' '.join('%-8s' % x if i > 1 else '%-18s' % x for i, x in enumerate(row)))
