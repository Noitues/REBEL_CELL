import json, sys
r = json.load(open(sys.argv[1]))
for n in sorted(r):
    for m in ('careful', 'plan', 'hungry'):
        if m not in r[n]: continue
        s = r[n][m]
        print('%-18s %-7s r3 mean %s med %s | att mean %s med %s | gap r3->breach %s gap<=1 %s%% | rank_wait %s attempts, %s%% of camps | breach rank %s | stall %s' % (n, m, s['rank3_mean'], s['rank3_med'], s['att'], s['med'], s['gap_rank3_to_breach'], s['gap0_share'], s['rank_wait'], s['rank_wait_share'], s['breach_rank'], s['stall']))
