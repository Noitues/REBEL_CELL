"""M10 batch b: CITY LOST / Core raid variants, then the package and its re-tune. python mk10b.py -> cfg10b.json"""
import sys, json
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M10')
from mk10 import c
CUTS = dict(cool=None, deal_next=None, wound=None, proxy=None)            # measured inert (cfg10a): COOL, dealt-first cards, wounds, the Proxy Relay
PKG = dict(CUTS, safe_wild=True, rank_choice='role2', city_lost_n=4, clean_first=True, core_retal=True)
PCF = dict(SOCKET_CHIP=True, BOTH=True, ELITE_SCH=4, K_SCH=6, CORE_DMG=50)
REV = dict(reveal='flawEK', rack_reveal=True)
C = [c('RD4_4_cf', dict(city_lost_n=4, clean_first=True)), c('RD4_5_cf', dict(city_lost_n=5, clean_first=True)), c('NR6_50', dict(core_retal=True), dict(CORE_DMG=50)),
     c('PKG', PKG, PCF), c('PKG_rev', dict(PKG, **REV), PCF),
     c('PKG_m12', dict(PKG, home_mult=1.2), PCF), c('PKG_m14', dict(PKG, home_mult=1.4), PCF),
     c('PKG_rev_m12', dict(PKG, home_mult=1.2, **REV), PCF), c('PKG_rev_m14', dict(PKG, home_mult=1.4, **REV), PCF),
     c('PKG_cl5_m13', dict(PKG, city_lost_n=5, home_mult=1.3), PCF), c('PKG_m13_plan532', dict(PKG, home_mult=1.3), dict(PCF, PLAN=[5, 3, 2])),
     c('PKG_rev_m13_plan532', dict(PKG, home_mult=1.3, **REV), dict(PCF, PLAN=[5, 3, 2]))]
json.dump(C, open('D:/rc_tmp/combat_concepts/D4_M10/cfg10b.json', 'w'), indent=1); print(len(C))
