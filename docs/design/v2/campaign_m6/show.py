import json, sys
fn = sys.argv[1]; pre = sys.argv[2] if len(sys.argv) > 2 else ''
r = json.load(open(fn))
print('%-22s %-7s %5s %4s %4s %5s | %5s %4s | %5s %5s %5s | %4s %4s %5s | %4s %4s %5s %5s | %4s %5s %5s' % ('name', 'mode', 'loss', 'B', 'C', 'win', 'att', 'med', 'raids', 'clean', 'tight', 'rep', 'lost', 'fell', 'rcl', 'death', 'chips', 'kch', 'cool', 'cSch', 'r3med'))
for n in r:
    if not n.startswith(pre): continue
    for m in ('careful', 'plan', 'hungry'):
        if m not in r[n]: continue
        s = r[n][m]
        print('%-22s %-7s %5.1f %4.1f %4.1f %5.1f | %5s %4s | %5.1f %5.3f %5.3f | %4.1f %4.1f %5.2f | %4.1f %4.2f %5.1f %5.2f | %4.1f %5.1f %5s' % (n, m, s['loss'], s['breached'], s['city_lost'], s['win'], s['att'], s['med'], s['raids'], s['clean_rate'], s['tight_rate'], s['repairs'], s['sites_lost'], s['fell'], s['reclaims'], s['deaths'], s['chips'], s['kchips'], s['cool_n'], s['clean_sch_camp'], s['rank3_med']))
