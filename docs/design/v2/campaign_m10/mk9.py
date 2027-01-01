"""M9 configs: the M8 pick Y plus each round-7 change alone, then all together. python mk9.py -> cfg9a.json"""
import sys, json
sys.dont_write_bytecode = True
Y = json.load(open('D:/rc_tmp/combat_concepts/D4_M9/cfg8n.json'))
Y = [c for c in Y if c['name'] == 'Y_le1_29_35_sp50'][0]
HOLD = {'N': 0.791, 'N-': 0.854, 'E': 0.788, 'K': 0.788, 'R': 0.804}      # combat9.json: nh1 / a1 paired (T1), applied at every tier
C1 = dict(home_gate='type'); C2 = dict(deal_next=True, star_w=True); C3 = dict(rank_choice='role', wound='fall')
C4 = dict(spread_dose_only=True); C4CFG = dict(JACK=[0, 9], POOL_MULT=HOLD)
C5 = dict(fr_sentry=True, fr_t1=True, safe_hand=True, proxy=True)


def cfg(name, lev=None, cf=None, modes=None, keep=None):
    d = json.loads(json.dumps(Y)); d['name'] = name
    d['lever_set'].update(lev or {}); d['cfg'].update(cf or {})
    if keep is not None: d['cfg']['CYC_KEEP'] = keep
    if modes: d['modes'] = modes
    return d


def all_lev(): return dict(C1, **C2, **C3, **C4, **C5)


if __name__ == '__main__':
    C = [cfg('BASE_Y'),
         cfg('C1_gate_type', C1), cfg('C1_gate_line', dict(home_gate='line')), cfg('C1_gate_type_le2', dict(C1, clean_max_down=2)),
         cfg('C2_deal_star', C2), cfg('C2_deal_star_card', dict(C2, pick='card')), cfg('C2_deal_star_p35', dict(C2, p_met=0.35)),
         cfg('C3_socket', dict(rank_choice='socket', wound='fall')), cfg('C3_refit', dict(rank_choice='refit', wound='fall')),
         cfg('C3_station', dict(rank_choice='station', wound='fall')), cfg('C3_role', C3), cfg('C3_role_wdown', dict(rank_choice='role', wound='down')),
         cfg('C4_spread', C4), cfg('C4_jack6', None, dict(JACK=[0, 9])), cfg('C4_hold', None, dict(POOL_MULT=HOLD)), cfg('C4_all', C4, C4CFG),
         cfg('C5_fr', dict(fr_sentry=True)), cfg('C5_fr_t1', dict(fr_sentry=True, fr_t1=True)), cfg('C5_safe', dict(safe_hand=True)), cfg('C5_proxy', dict(proxy=True)),
         cfg('C5_all', C5), cfg('ALL', all_lev(), C4CFG)]
    json.dump(C, open('D:/rc_tmp/combat_concepts/D4_M9/cfg9a.json', 'w'), indent=1); print(len(C), 'configs')
