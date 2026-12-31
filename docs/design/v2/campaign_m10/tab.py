import json
R = {}
for f in ('cfg_m7_out.json', 'cfg_diag_out.json', 'cfg_rack_out.json'): R.update(json.load(open('D:/rc_tmp/combat_concepts/D4_M7/' + f)))
K = ('loss', 'win', 'att', 'med', 'win_runs', 'win_med', 'raids', 'clean_rate', 'home_hits', 'inf_held', 'peak_inf', 'bugs_run', 'held_end', 'ncards', 'chips', 'rank3_med', 'rank_wait_share', 'deaths', 'breached', 'city_lost')
print('name mode ' + ' '.join(K))
for n in ('B6_M6base', 'B6_pools', 'B6_pools_BP7', 'B6_newBP', 'R_b_noinf', 'R_c_ranktop_only', 'R_c_rank', 'R_a_mix', 'ALL_mix_oldpools', 'ALL_mix_BP7', 'ALL_mix', 'ALL_chip', 'ALL_card', 'ALL_cardD'):
    for m, s in R[n].items(): print(n, m, ' '.join(str(s.get(k)) for k in K))
