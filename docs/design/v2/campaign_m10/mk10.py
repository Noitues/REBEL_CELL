"""M10 configs: each open candidate alone on the M9 pick (R_B_rack80). python mk10.py NAME -> cfg10NAME.json"""
import sys, json
sys.dont_write_bytecode = True
OUT = 'D:/rc_tmp/combat_concepts/D4_M10/'


def c(name, lev=None, cf=None, modes=None, bp=None):
    d = dict(name=name, lever_set=lev or {}, cfg=cf or {})
    if modes: d['modes'] = modes
    if bp: d['bp'] = bp
    return d


SETS = {
    'smoke': [c('BASE'), c('RD9_star', dict(reveal='star')), c('RD9_flawEK', dict(reveal='flawEK')), c('RD4_3', dict(city_lost_n=3, clean_first=True)),
              c('HT5_home', dict(raid_gain='home')), c('NR6_36', dict(core_retal=True)), c('HQ4', dict(g2_gate=True), dict(SOCKET_CHIP=True)),
              c('RD8', dict(safe_wild=True, proxy_cut='half')), c('CP7', dict(rack_reveal=True), dict(BOTH=True, ELITE_SCH=4, K_SCH=6))],
    'a': [
        c('BASE'),
        # 1. RD9 stars decrypt the raid
        c('RD9_star', dict(reveal='star')), c('RD9_star_p4', dict(reveal='star', reveal_price=4)), c('RD9_flaw', dict(reveal='flaw')),
        c('RD9_flawEK', dict(reveal='flawEK')), c('RD9_flawEK_c1', dict(reveal='flawEK', reveal_cap=1)),
        # 2. RD4 CITY LOST reachable
        c('RD4_3', dict(city_lost_n=3)), c('RD4_3_cf', dict(city_lost_n=3, clean_first=True)), c('RD4_4', dict(city_lost_n=4)),
        c('RD4_3_cf_d5', dict(city_lost_n=3, clean_first=True), dict(DOSE_EVERY=5)), c('RD4_4_d5', dict(city_lost_n=4), dict(DOSE_EVERY=5)),
        # 3. HT5 raid strength from Heat gained (+ the hungry payoff)
        c('HT5_home', dict(raid_gain='home')), c('HT5_floor', dict(raid_gain='home_floor')), c('HT5_known', dict(raid_gain='known')), c('HT5_both', dict(raid_gain='both')),
        c('HT5_floor_pay', dict(raid_gain='home_floor'), dict(BOTH=True, ELITE_SCH=4, K_SCH=6)),
        # 4. NR6 Core retaliation raid
        c('NR6_36', dict(core_retal=True)), c('NR6_44', dict(core_retal=True), dict(CORE_DMG=44)),
        # 5. CP7 hungry-only reward
        c('CP7_rackrev', dict(rack_reveal=True)), c('CP7_pay', None, dict(BOTH=True, ELITE_SCH=4, K_SCH=6)),
        # 6. HQ4 rank menu
        c('HQ4_socket', dict(rank_choice='socket'), dict(SOCKET_CHIP=True)), c('HQ4_refit', dict(rank_choice='refit')),
        c('HQ4_station', dict(rank_choice='station', g2_gate=True)), c('HQ4_role2', dict(rank_choice='role2', g2_gate=True), dict(SOCKET_CHIP=True)),
        c('HQ4_m9_socket', dict(rank_choice='socket')), c('HQ4_m9_station', dict(rank_choice='station')),
        # 7. RD8 Safehouse / Proxy Relay
        c('RD8_safe_wild', dict(safe_wild=True)), c('RD8_proxy_half', dict(proxy_cut='half')),
        c('RD8_no_safe', dict(safe_hand=None)), c('RD8_no_proxy', dict(proxy=None)),
        # 8. concept cuts that might cost nothing
        c('CUT_no_cool', dict(cool=None)), c('CUT_no_deal', dict(deal_next=None)), c('CUT_no_wound', dict(wound=None)), c('CUT_no_safe_proxy', dict(safe_hand=None, proxy=None)),
    ],
}

if __name__ == '__main__':
    k = sys.argv[1]; json.dump(SETS[k], open(OUT + 'cfg10%s.json' % k, 'w'), indent=1); print(len(SETS[k]), 'configs')
