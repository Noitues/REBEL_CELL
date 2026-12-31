"""D4-E12 Shifting Waves, twelfth pass = E11 + Trigger on ring +2 only + the SET step choice at END TURN (E_E12; see rules.md). (E11 = E10 without Trace (cards cost RAM only; no lockdown) + the netrun layer (HP carries from fight to fight,
Router normals / Elite / Server Rack nodes, heal knobs). (E10 = E9 + HP-first planner score, Trigger-kill refund, harder early turns.)
(E9 = E8 + skill ceiling and choice fixes: Brace card / whole-landing SHIELD (avoidance),
soak choice at END TURN (HP or slice pips), hits below HP so growth bites, Ring HP 2 per sector, sensible-novice policy (tuning/fast.py).
(E8: small-count economy drawn as pips, defense types, sealed climax Ring, Hold, V3 Twist.) - rules as code.
    python sim.py --selftest | --quick [N]
"""
import sys, os, random, pickle, json
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/_common_K')
import census
HERE = os.path.dirname(os.path.abspath(__file__))
E = os.environ.get
# N1: per-tier combat table. E_TIER=k sets these knob defaults; an explicit E_* in the environment still wins. T1 = E12 (set by the caller's env).
TIER = int(E('E_TIER', 1))
TIER_TABLE = {1: {},
              2: {'E_NODEN': '0,0,10,3,6,0'},                                             # T2: normal climax 3 units / width 6 (no Ring)
              3: {'E_NODEN': '0,0,10,3,6,0', 'E_WU': '3', 'E_WMAX': '5'},                 # T3: + waves of 3 units / width 5 (every node)
              4: {'E_NODEN': '0,0,10,3,6,0', 'E_WU': '3', 'E_WMAX': '6'}}                 # T4: + waves of 3 units / full ring (every node)
for _k, _v in TIER_TABLE[TIER].items(): os.environ.setdefault(_k, _v)

# ---- numbers (all stated in rules.md; env knobs E_* override for tuning). Every count is a small integer, drawn as pips. ----
WOUND = E('E_WOUND', 'cap')           # wounds: 'minus' = each HP lost lowers the hit by 1 | 'cap' = hit = HP left, capped | 'capw' = hit <= HP left per sector of width
HIT_CAP = int(E('E_HITCAP', 4))         # chevrons per slice never exceed this (growth included)
MAXHP = int(E('E_MAXHP', 30));   # E11: the operative's RUN HP (carries over the whole netrun)
EHP = int(E('E_EHP', 10)); HAND = 5
NWAVES = int(E('E_NW', 4))              # the printed lineup: N waves, one enters the outer ring per turn
TURN_CAP = NWAVES + 8                  # E11: room for an elite / Rack lineup with extra waves
SECT = 6; NRING = 3; RANGE = 2; ADJ_RANGE = 1
STEPS = [int(x) for x in E('E_STEPS', '0,0,1,1,1,2').split(',')]      # the shared wave rotation (printed 3 turns ahead), steps {0,+1,+2}
STRIKE_DMG = int(E('E_STRIKE', 2))
REPAIR_HEAL = int(E('E_REPH', 1))
ADJ_HITS = [int(E('E_AH1', 2)), int(E('E_AH2', 3))]
ADJ_CYCLE = 3; ADJ_OFF = int(E('E_AOFF', 2))
ADJ_DEPTH = {0: 2, 1: 1, 2: 1}
ADJ_ARMOR_PH = int(E('E_AARM', 2))      # the Adjuster is armored in this phase (its strike phase; E7's Block 8); -1 = never
GROW = int(E('E_GROW', 1))              # +1 hit per ring traveled unhit
# per-kind numbers PER SECTOR OF WIDTH: hp (segments), sh (shield pips), hit (chevrons, landed on EVERY covered slice), defense profile
DEF_W = E('E_DEFS', '')                 # ablation knob: 'noshield' (Jammer plain), 'noarmor' (Payload + Adjuster plain), 'noseal' (Ring plain)
UNIT = {'Packet': dict(hp=int(E('E_PHP', 3)), hit=int(E('E_PKT', 2)), sh=0, defense='plain', widths=(1, 2, 3)),
        'Worm': dict(hp=int(E('E_WHP', 3)), hit=int(E('E_WRM', 2)), sh=0, defense='plain', wear=int(E('E_WEAR', 1)), widths=(2, 3)),
        'Jammer': dict(hp=int(E('E_JHP', 2)), hit=int(E('E_JAM', 1)), sh=int(E('E_JSH', 1)), defense='shield', widths=(1, 2)),
        'Payload': dict(hp=int(E('E_YHP', 4)), hit=int(E('E_PAY', 3)), sh=0, defense='armor', widths=(2,)),
        'Ring': dict(hp=int(E('E_RHP', 2)), hit=int(E('E_RHIT', 2)), sh=0, defense=E('E_RINGDEF', 'plain'), widths=(6,)),     # width 6 = a ring (climax only); sealed on ring +2
        'Adjuster': dict(hp=EHP, hit=0, sh=0, defense='armor', widths=(1,))}
if 'noshield' in DEF_W: UNIT['Jammer'].update(sh=0, defense='plain')
if 'noarmor' in DEF_W: UNIT['Payload']['defense'] = 'plain'; ADJ_ARMOR_PH = -1
if 'noseal' in DEF_W: UNIT['Ring']['defense'] = 'plain'
ARMOR = 1                               # armor: each incoming hit is reduced by 1 (a gun shot of 1 does nothing)
SHIELD_REGEN = int(E('E_SREGEN', 0))    # a unit shield regrows this many pips per turn if unhit (0 = no regrowth)
KIND_W = [('Packet', int(E('E_KP', 55))), ('Worm', int(E('E_KW', 20))), ('Jammer', int(E('E_KJ', 25))), ('Payload', int(E('E_KY', 15)))]   # normal-wave kind weights
WAVE_UNITS = int(E('E_WU', 2))          # units per normal wave
WAVE_WMAX = int(E('E_WMAX', 4))         # total width cap of a normal wave
CLIMAX_UNITS = int(E('E_CU', 3)); CLIMAX_WMAX = int(E('E_CWMAX', 6))     # the last wave: a Payload + 2 more, up to the full ring
RING_P = float(E('E_RINGP', 0.3))      # chance that the climax wave is instead ONE width-6 Ring
RING_GROW = E('E_RINGGROW', '0') == '1'  # off: the Ring does not grow (it cannot be hit while sealed, so it would always grow)
RING_TRIG = E('E_RINGTRIG', '0') == '1'  # off: the climax Ring is never a Trigger target (a Trigger would consume the boss)
WARD = int(E('E_WARD', 1))             # Adjuster boss effect: while it lives, a unit covering the Adjuster's sector takes WARD less from each gun shot and Strike
SL = {
    'SHIELD': dict(hp=int(E('E_SHP', 2)), role='shield'), 'BULWARK': dict(hp=2, role='shield'),
    'THORN': dict(hp=2, role='shield', thorn=1),
    'TURRET': dict(hp=int(E('E_THP', 2)), role='turret', shots=int(E('E_TSHOT', 1))), 'BURST': dict(hp=int(E('E_BHP', 2)), role='burst', shots=int(E('E_BSHOT', 2))),
    'RAILGUN': dict(hp=2, role='burst', shots=3), 'DECOY': dict(hp=2, role='decoy'),
    'REPAIR': dict(hp=int(E('E_RPHP', 2)), role='repair'), 'CACHE': dict(hp=2, role='cache'),
}
SHOT = 1                                # every gun shot is 1
# ---- E9 ----
NBRACE = int(E('E_NBRACE', 1))          # Brace copies in the deck (0 = off): the slice you pick blocks the next landing on it entirely this turn
BRACE_CHIP = E('E_BRCHIP', '0') == '1'  # off: a braced landing does nothing at all (no chip, no wear, no jam)
SHIELD_WHOLE = E('E_SHWHOLE', '0') == '1'  # on: a SHIELD slice blocks the whole of its first landing each turn (still chipped); later landings that turn: SHIELD_BLOCK
SOAK = E('E_SOAK', 'slice')             # soak choice at END TURN: 'off' | 'stance' (all slices or none) | 'slice' (pick the slices that soak)
SOAK_MAX = int(E('E_SOAKMAX', 3))       # 'slice': all subsets when at most this many slices could soak, else none / all / each single slice
OVERKILL = E('E_OVERKILL', '0') == '1'  # coordinator ask: a Trigger hit that kills a unit carries its leftover pips inward (next unit, else the tower)
BANK = int(E('E_BANK', 0))               # coordinator ask: up to BANK unspent RAM carries into the next turn
# ---- E10 ----
REFUND = E('E_REFUND', 'ram')           # Trigger-kill refund: 'ram' (+1 RAM this turn) | 'draw' (draw 1 card) | 'off'
REFCAP = int(E('E_REFCAP', 1))          # refunds per turn at most
RAM_EARLY = [int(x) for x in E('E_RAMEARLY', '').split(',') if x]     # RAM on turns 1, 2, ... (then the wheel's RAM); '' = off
HAND_EARLY = [int(x) for x in E('E_HANDEARLY', '').split(',') if x]   # hand size on turns 1, 2, ... (then HAND); '' = off
EARLY_WAVES = [int(x) for x in E('E_EARLYW', '').split(',') if x]     # 'units,width cap' for waves 1 and 2 (denser opening); '' = off
EARLY_N = int(E('E_EARLYN', 1))         # how many opening waves EARLY_WAVES / EARLY_GROW apply to (1 = wave 1 only)
EARLY_GROW = int(E('E_EARLYG', 0))      # the opening waves enter with this much growth already (+hit chevrons; 0 = off)
# ---- E12 (make the third printed turn matter) ----
E12 = set(x for x in E('E_E12', 'trig2,set').split(',') if x and x != 'off')   # 'set' | 'retain' | 'twd' | 'tag' | 'trig2' (comma list; 'off' = E11)
SET_STEPS = [int(x) for x in E('E_SETSTEPS', '0,1,2').split(',')]       # 'set': the values END TURN may give next turn's step
RETAIN = int(E('E_RETAIN', 5))                                           # 'retain': unplayed cards kept at END TURN (at most this many); the hand refills to HAND
# ---- E11 ----
def _node(spec):
    """'extra waves, entry growth, Adjuster HP, climax units, climax width cap, Ring chance %' -> (xw, grow, ahp, cu, cwmax, ringp)"""
    v = [int(x) for x in spec.split(',')]
    return (v[0], v[1], v[2], v[3], v[4], v[5] / 100.0)


NODE_N = _node(E('E_NODEN', '0,0,10,2,3,0'))    # Router normal: climax of 2 units, width cap 3 (E12; E11 4), no Ring (E10: 3, 6, 30 %)
ELITE = _node(E('E_ELITE', '0,0,10,3,6,30'))    # Elite node: extra waves, entry growth (+hit chevrons on every unit), Adjuster HP, climax units / width / Ring % (E11: the E10 climax)
RACK = _node(E('E_RACK', '1,0,10,3,6,30'))      # Server Rack (the last node, elite strength): the Elite plus one extra wave
KRACK = _node(E('E_KRACK', E('E_ELITE', '0,0,10,3,6,30')))   # E12b: the layer-4 Rack (map 'K'); default = the Elite lineup
T2EX = set(x for x in E('E_T2EX', '').split(',') if x)        # E12b: nodes where trig2 still allows a ring +1 Trigger (Rack exemption)
TADJ = E('E_TADJ', '0') == '1'      # M7: under trig2 a Trigger also reaches ring +1 while the Adjuster is on the board (alive), at any node


def trig_rings(st):
    """rings a Trigger can fire (E12 trig2: ring +2 only; E12b exemption nodes and, M7 E_TADJ, a live Adjuster add ring +1)"""
    if 'trig2' not in E12 or st['node'] in T2EX: return (1, 2)
    if TADJ and st['adj']['hp'] > 0 and not st.get('noadj'): return (1, 2)
    return (2,)
RUN_SHAPE = E('E_RUN', 'N,N,E,N,R').split(',')                       # the netrun: fight nodes in order ('N' Router normal, 'E' Elite, 'R' Server Rack, 'REST')
HEAL = E('E_HEAL', 'rest')                                           # 'none' | 'rest' (a REST node before the Rack) | 'post' (after every won fight) | 'rest+post'
REST_PCT = int(E('E_RESTPCT', 30))                                   # REST heals this % of RUN HP (rounded down to whole pips)
POST_HEAL = int(E('E_POSTHEAL', 1))                                  # pips healed after every won fight ('post')
RING_WOUND = E('E_RINGWOUND', 'cap')    # the Ring's wound rule ('cap' = E8; 'capw' = hit <= HP left per sector)
SLICE_RULE = E('E_SLICE', 'chip')       # 'chip': each landing hit costs the slice 1 pip (2 HP = intact / cracked / broken) | 'soak': the slice soaks pip for pip
SHIELD_BLOCK = int(E('E_SHB', 2))       # chip rule: a SHIELD slice blocks up to this much of one hit (other slices block 1)
WHEELS = {
    'Breaker': dict(slices=['BURST', 'SHIELD', 'TURRET', 'SHIELD', 'BURST', 'REPAIR'], ram=int(E('E_RAM', 4))),
    'Ghost': dict(slices=['SHIELD', 'DECOY', 'TURRET', 'REPAIR', 'DECOY', 'CACHE'], ram=2),
}
WHEEL = E('E_WHEEL', 'Breaker')
# ---- B1 build hooks (all off by default) ----
FW_CHIPS = [(c.split(':')[0], int(c.split(':')[1])) for c in E('E_FW', '').split(',') if c]
FW_SHOT = int(E('E_FWSHOT', 1)); FW_BLOCK = int(E('E_FWBLOCK', 1))
FREESOAK = int(E('E_FREESOAK', 0))
# M2 (Q2): INFECTED in the combat deck. E_BUG Bug cards (0 RAM; when drawn it takes the draw, drains BUG_DRAIN RAM this turn, exhausts).
NBUG = int(E('E_BUG', 0)); BUG_DRAIN = int(E('E_BUGDRAIN', 1))
NTRIG = int(E('E_NTRIG', 2))
DECK = sorted(E('E_DECK').split(',') if E('E_DECK') else ['Nudge', 'Nudge', 'Spin2', 'Spin2', 'Spin3', 'Strike', 'Shove', 'Pull', 'Hold', 'Twist', 'Firewall'] + ['Trigger'] * NTRIG + ['Brace'] * NBRACE + ['Bug'] * NBUG)
WAVE_CARDS = {'Hold', 'Stall', 'Shove', 'Pull', 'Twist', 'Firewall', 'Trigger'}
TOWER_CARDS = {'Nudge', 'Spin2', 'Spin3', 'Swap', 'Brace'}
COLLIDE = int(E('E_COL', 1)); FW_DMG = int(E('E_FWD', 1)); FW_UNITS = int(E('E_FWU', 2))
RIDER = int(E('E_RIDER', 1))
V3 = E('E_V3', '1') == '1'              # E8 default ON: Twist turns ONE ring (1 or 2) +/-1 extra on its next step, an alignment lever
QTURN = E('E_QTURN', '1') == '1'        # a ring queued behind a Stall still turns by the printed step (Stall is history; E_DECK only)
COST = {'Nudge': 1, 'Spin2': 1, 'Spin3': int(E('E_CSP3', 1)), 'Swap': 1, 'Strike': 1,
        'Stall': 2, 'Shove': int(E('E_CSHOVE', 2)), 'Pull': int(E('E_CPULL', 0)), 'Twist': int(E('E_CTW', 0)), 'Firewall': int(E('E_CFW', 2)),
        'Trigger': int(E('E_CTRIG', 1)), 'Hold': int(E('E_CHOLD', 0)), 'Brace': int(E('E_CBRACE', 1)), 'Bug': 0}
SHIELD_FLOOR = int(E('E_FLOOR', 0))   # the E7 floor (a shield survives a blocking hit at 1) is off in E8: a pip lost is a pip lost
# stars: the win is its own star (its own reward); three of the four challenges are drawn per fight (seeded), each +1 star with its reward type
STAR_CARD = int(E('E_SCARD', 8)); STAR_CLEAN = int(E('E_SCLEAN', 0)); STAR_SCRAP = int(E('E_SSCRAP', 1))
CHALLENGE_ORDER = ['scrap', 'card', 'daemon', 'clean']      # E11: 'clean' replaces E10's Trace challenge
CHALLENGES = {'scrap': ('scrap', 'no slice broken' if STAR_SCRAP == 0 else f'at most {STAR_SCRAP} slice broken'), 'card': ('card', f'{STAR_CARD}+ Trigger hits on units'),
              'daemon': ('daemon', 'kill the Adjuster'), 'clean': ('clean', 'take 0 HP this fight' if STAR_CLEAN == 0 else f'take at most {STAR_CLEAN} HP this fight')}
# the census score works in small counts: every HP-like term x SCORE_K (E7 numbers were ~5x larger)
SCORE_K = float(E('E_SCOREK', 4.0))


BRKW = float(E('E_BRKW', 0))           # E9 census score: each slice broken this turn costs BRKW more (an ability lost for the fight), x SCORE_K


def score_old(o): return SCORE_K * (o['dealt'] - 1.4 * o['taken'] - census.SLW * o.get('slost', 0) - BRKW * o.get('brk', 0)) + 25 * o['kills']


# ---- E10: HP-first score. Ranks by HP lost first, then slice pips lost, then (heavily down-weighted) damage dealt / kills as tie-breaks.
SCORE_MODE = E('E_SCORE', 'hp')        # 'hp' (E10) | 'old' (E9: damage dealt weighed above HP)
HPW = float(E('E_HPW', 1000))          # per HP lost
PIPW = float(E('E_PIPW', 50))          # per slice pip lost (a broken slice costs BRKW pips more)
TIEW = float(E('E_TIEW', 0.25))        # x the E9 damage terms (SCORE_K x dealt + 25 per kill): dealing 1 = 1, a Payload / Adjuster kill = 6.25


def score_hp(o): return -HPW * o['taken'] - PIPW * (o.get('slost', 0) + BRKW * o.get('brk', 0)) + TIEW * (SCORE_K * o['dealt'] + 25 * o['kills'])


def _score(o): return score_hp(o) if SCORE_MODE == 'hp' else score_old(o)


census.score = _score


# ---------------- units and rings ----------------
def covers(u): return [(u['s'] + i) % SECT for i in range(u['w'])]


def cells(ring):
    out = [None] * SECT
    for u in ring['units']:
        for s in covers(u): out[s] = u
    return out


def unit_hp(kind, w): return UNIT[kind]['hp'] * w


def mk_unit(uid, kind, w, s):
    hp = unit_hp(kind, w); sh = UNIT[kind]['sh'] * w
    return dict(id=uid, kind=kind, w=w, s=s, hp=hp, mx=hp, sh=sh, shmx=sh, g=0, h=0)


def pick_kind(r):
    tot = sum(w for _, w in KIND_W); x = r.random() * tot
    for k, w in KIND_W:
        if x < w: return k
        x -= w
    return KIND_W[-1][0]


def gen_lineup(r, nw=None, cl=None):
    """the printed lineup: list of waves; a wave = list of (kind, width, sector). Kinds and widths are shown from the start; sectors when the wave enters ring 2."""
    waves = []; nw = NWAVES if nw is None else nw
    for i in range(nw):
        climax = i == nw - 1
        cu, cw, rp = (CLIMAX_UNITS, CLIMAX_WMAX, RING_P) if cl is None else cl
        n, wmax = (cu, cw) if climax else (WAVE_UNITS, WAVE_WMAX)
        if EARLY_WAVES and i < EARLY_N: n, wmax = EARLY_WAVES
        specs = []
        if climax and r.random() < rp: specs = [('Ring', 6)]; n = 1
        elif climax: specs.append(('Payload', r.choice(UNIT['Payload']['widths'])))
        while len(specs) < n:
            k = pick_kind(r); specs.append((k, r.choice(UNIT[k]['widths'])))
        while sum(w for _, w in specs) > wmax and specs[0][0] != 'Ring':          # trim to the width cap (widest last-drawn first, never below 1)
            j = max(range(len(specs)), key=lambda j_: (specs[j_][1], j_))
            if specs[j][1] == 1: specs.pop(j)
            else: specs[j] = (specs[j][0], specs[j][1] - 1)
        out = []
        for _try in range(200):
            free = [True] * SECT; out = []; ok = True
            for k, w in specs:
                opts = [s for s in range(SECT) if all(free[(s + i) % SECT] for i in range(w))]
                if not opts: ok = False; break
                s = r.choice(opts)
                for i in range(w): free[(s + i) % SECT] = False
                out.append((k, w, s))
            if ok: break
        waves.append(out)
    return waves


def enter_wave(st, i):
    us = []
    for k, w, s in st['lineup'][i]:
        us.append(mk_unit(st['uid'], k, w, s)); st['uid'] += 1
        if i < EARLY_N and EARLY_GROW and k != 'Ring': us[-1]['g'] = EARLY_GROW
        if st.get('ngrow') and k != 'Ring': us[-1]['g'] = min(HIT_CAP, us[-1]['g'] + st['ngrow'])     # E11 elite / Rack: every unit enters grown
    return dict(units=us, wave=i)


def new_use(): return dict(strike_plain=0, strike_shield=0, strike_armor=0, strike_sealed=0, strike_adj=0,
                           trig_plain=0, trig_shield=0, trig_armor=0, trig_sealed=0, trig_n=0, trig_hit=0, trig_twist=0,
                           gun_blocked=0, gun_shield=0, gun_sealed=0, gun_shots=0, soak_pips=0, braced=0, sh_whole=0, landings=0, refunds=0, trig_kill=0, free_soak=0, fw_shots=0, bugs=0)


def node_cfg(node):
    """E11 node strength over the normal lineup: (extra waves, entry growth, Adjuster HP). 'N' Router normal | 'E' Elite | 'R' Server Rack."""
    if node == 'E': return ELITE
    if node == 'R': return RACK
    if node == 'K': return KRACK
    return NODE_N


def new(seed, hp=None, node='N'):
    """a fresh fight. hp = the operative's run HP coming in (E11: carries over; None = full RUN HP); node = 'N' | 'E' | 'R'"""
    r = random.Random(seed * 7919 + 13)
    noadj = node.endswith('-'); node = node.rstrip('-')     # N1: a trailing '-' = this fight has no Adjuster (same lineup draws)
    xw, ngrow, ahp, cu, cw, rp = node_cfg(node)
    lineup = gen_lineup(r, NWAVES + xw, (cu, cw, rp))
    sched = [r.randrange(SECT) for _ in range(20)]
    rsched = [r.choice(STEPS) for _ in range(60)]
    ch = sorted(r.sample(CHALLENGE_ORDER, 3), key=CHALLENGE_ORDER.index)
    cfg = WHEELS[WHEEL]
    wheel = [dict(t=t, hp=SL[t]['hp'], mx=SL[t]['hp'], jam=0) for t in cfg['slices']]
    for chip, i in FW_CHIPS: wheel[i]['fw'] = chip
    hp = MAXHP if hp is None else hp
    st = dict(hp=hp, hp0=hp, node=node, ngrow=ngrow, turn=1, ram=cfg['ram'], hand=[], pile=list(DECK), discard=[], wheel=wheel, rot=0,
              rings=[], lineup=lineup, nfut=0, uid=1, sched=sched, rsched=rsched, twist=0, nstrike=0, ablock=0, brace=[0] * SECT, shu=[0] * SECT, soak=None, bank=0, oc=[], stall=[],
              fw=[0] * SECT, apull=0, twr=(0, 0), hold=0, adj=dict(id=0, kind='Adjuster', hp=ahp, mx=ahp, sh=0, shmx=0, g=0, h=0, w=1, s=0), rider=0,
              raw=0, dealt=0, taken=0, kills=0, done=False, elog=[], tlog=[], carry=0,
              interf=0, challenges=ch, twl=(), use=new_use(), refn=0, ndraw=0, dseed=seed, refl=[], twp=0, setx=None, noadj=noadj, fsoak=FREESOAK)
    if noadj: st['adj']['hp'] = 0; st['adj']['mx'] = 0
    # ring 0 starts empty (nothing lands on turn 1), ring 1 = wave 1, ring 2 = wave 2; wave k lands at the end of turn k + 1
    st['rings'] = [dict(units=[], wave=-1), enter_wave(st, 0), enter_wave(st, 1)]; st['nfut'] = 2
    return st


def clone(st):
    n = dict(st)
    n['hand'] = list(st['hand']); n['pile'] = list(st['pile']); n['discard'] = list(st['discard'])
    n['wheel'] = [dict(s) for s in st['wheel']]
    n['rings'] = [dict(units=[dict(u) for u in r['units']], wave=r['wave']) for r in st['rings']]
    n['brace'] = list(st['brace']); n['shu'] = list(st['shu']); n['oc'] = list(st['oc']); n['stall'] = list(st['stall']); n['fw'] = list(st['fw']); n['elog'] = []; n['tlog'] = list(st['tlog'])
    n['adj'] = dict(st['adj']); n['use'] = dict(st['use']); n['refl'] = list(st.get('refl', ()))
    return n


census.CLONE_FN = clone


# ---------------- helpers ----------------
def slice_at(st, s): return (s - st['rot']) % SECT
def sector_of(st, i): return (i + st['rot']) % SECT
def adj_phase(turn): return (turn + ADJ_OFF) % ADJ_CYCLE


def adj_cell(st, turn=None, nstrike=None):
    t = st['turn'] if turn is None else turn
    ns = st['nstrike'] if nstrike is None else nstrike
    d = ADJ_DEPTH[adj_phase(t)]
    if t == st['turn'] and st.get('apull'): d -= 1
    return d, st['sched'][ns]


def adj_alive(st): return st['adj']['hp'] > 0
def adj_down(st): return not adj_alive(st) and not st.get('noadj')     # N1: the Adjuster was killed (a win); never true in a no-Adjuster fight
def adj_in_range(st): return adj_alive(st) and adj_cell(st)[0] <= ADJ_RANGE


def adj_next_in_range(st):
    for k in range(ADJ_CYCLE + 1):
        if adj_phase(st['turn'] + k) in (1, 2): return k
    return 0


def adjuster(st):
    d, s = adj_cell(st); return d, s, st['adj']


def adj_hp(st): return st['adj']['hp']


def warded(st, u):
    """Adjuster boss effect: a ring unit covering the Adjuster's sector (any ring, any phase, while it lives) is warded: -WARD per gun shot / Strike"""
    return WARD > 0 and u['kind'] != 'Adjuster' and adj_alive(st) and adj_cell(st)[1] in covers(u)


def active(sl): return sl['hp'] > 0 and sl['jam'] == 0


def defense(st, u, d):
    """the unit's defense state now: 'plain' | 'shield' (pips left) | 'armor' | 'sealed' (Ring on ring +2)"""
    if u['kind'] == 'Adjuster': return 'armor' if adj_phase(st['turn']) == ADJ_ARMOR_PH else 'plain'
    df = UNIT[u['kind']]['defense']
    if df == 'sealed': return 'sealed' if d == 2 else 'plain'
    if df == 'shield': return 'shield' if u['sh'] > 0 else 'plain'
    return df


def sealed(st, d, u): return defense(st, u, d) == 'sealed'


def absorb(df, sh, n, ward=0):
    """pure: one incoming hit of n on a unit with defense df and sh shield pips -> (shield pips lost, hp lost budget).
    Order: sealed eats it; armor and ward take off first; then shield pips; the rest goes to HP."""
    if df == 'sealed': return 0, 0
    n = max(0, n - ward - (ARMOR if df == 'armor' else 0))
    s = min(sh, n)
    return s, n - s


def hurt(st, d, u, n, src):
    """apply one hit of n from src ('gun' | 'strike' | 'trig' | 'fw' | 'bump') to unit u on ring d; returns pips removed (shield + HP).
    Ward (-WARD) applies to gun shots and Strike only."""
    wd = WARD if (src in ('gun', 'strike') and warded(st, u)) else 0
    df = defense(st, u, d)
    s, rest = absorb(df, u['sh'], n, wd)
    h = min(u['hp'], rest)
    u['sh'] -= s; u['hp'] -= h; st['dealt'] += s + h
    if s + h > 0: u['h'] = 1
    return s + h


def unit_hit(u):
    """per-sector hit (chevrons): base + growth, lowered by wounds (rule WOUND), never below 0, at most HIT_CAP"""
    base = UNIT[u['kind']]['hit'] + u['g']; lost = u['mx'] - u['hp']
    wr = RING_WOUND if u['kind'] == 'Ring' else WOUND
    if wr == 'minus': v = base - lost
    elif wr == 'cap': v = min(base, u['hp'])
    else: v = min(base, -(-u['hp'] // u['w']))
    return max(0, min(HIT_CAP, v))


def hit_value(st, u):
    if u['kind'] == 'Adjuster': return ADJ_HITS[st['nstrike'] % len(ADJ_HITS)]
    return unit_hit(u)


def step(st, k, d=None):
    """the printed wave step at the end of turn st.turn + k (+ a pending Twist on k = 0; V3: only on ring d = the twisted ring)"""
    if st.get('hold'): x = 0 if k == 0 else st['rsched'][st['turn'] - 2 + k]
    else: x = st['rsched'][st['turn'] - 1 + k]
    if k == 0:
        x += st['twist']
        if d is not None and st['twr'][0] == d and not twdelay(d): x += st['twr'][1]
        if d == 1 and st.get('twp'): x += st['twp']            # E12 'twd': the Twist played last turn on ring +2 turns this ring now
    elif k == 1 and d == 1 and st['twr'][0] == 2 and twdelay(2): x += st['twr'][1]
    return x


def twdelay(d):
    """E12: is a Twist on ring d delayed to the wave's last step? 'twd' (ring +2 only, always delayed) | 'twl' (Twist turns a wave's LAST step before it lands:
    ring +1 at this END TURN, ring +2 at the end of next turn)"""
    return 'twd' in E12 or ('twl' in E12 and d == 2)


def schedule(st): return [step(st, k) for k in range(3)]
def arrival_sector(st, d, s): return (s + sum(step(st, i, d - i) for i in range(d))) % SECT


def hover_path(st, d, s):
    pts = [(d, s)]; cur = s
    for i in range(d):
        cur = (cur + step(st, i, d - i)) % SECT; pts.append((d - 1 - i, cur))
    return pts


def waves_left(st):
    """lineup waves not yet resolved: still to enter + still on the board"""
    return (len(st['lineup']) - st['nfut']) + sum(1 for r in st['rings'] if r['units'])


def board_units(st): return [(d, u) for d, r in enumerate(st['rings']) for u in r['units']]


def _advance(s):
    """start the next turn of a forecast copy with an empty hand (the player plays nothing more)"""
    s['hand'] = []; s['done'] = False; s['elog'] = []; s['tlog'] = []; s['dealt'] = s['taken'] = s['kills'] = s['raw'] = 0
    s['brace'] = [0] * SECT; s['shu'] = [0] * SECT; s['oc'] = []; s['stall'] = []; s['rider'] = 0; s['apull'] = 0; s['hold'] = 0; s['refn'] = 0; s['refl'] = []


def outlook(st, turns=NRING):
    """[(k, end-turn log, ids on the board before, ids after)] for this END TURN (k = 0) and the next ones, if the player plays nothing more."""
    s = clone(st); out = []
    s['hp'] = 10 ** 6
    if s['done']: _advance(s)
    for k in range(turns):
        if status(s): break
        before = {u['id'] for _, u in board_units(s)}
        end_turn(s, None)
        out.append((k, list(s['elog']), before, {u['id'] for _, u in board_units(s)}))
        _advance(s)
    return out


def fate(st, turns=NRING):
    """uid -> ('lands', k, [(sector, slice type, hit, HP to you)]) | ('dies', k) | ('waits', None)"""
    res = {}
    for k, lg, before, after in outlook(st, turns):
        for uid in before - after:
            if uid in res: continue
            hits = [(e[1], e[9], e[4], e[7]) for e in lg if e[0] == 'hit' and e[14] == uid]
            res[uid] = ('lands', k, hits) if hits else ('dies', k)
    for _, u in board_units(st): res.setdefault(u['id'], ('waits', None))
    return res


def forecast(st):
    f = fate(st); out = []
    for d, r in enumerate(st['rings']):
        out.append([dict(id=u['id'], kind=u['kind'], k=f[u['id']][1], hits=f[u['id']][2]) for u in r['units'] if f[u['id']][0] == 'lands'])
    return out


def landing(st, k):
    """per sector: [(kind, hit)] landing at the end of turn st.turn + k if the player plays nothing more, AFTER our guns fire"""
    res = [[] for _ in range(SECT)]
    ol = outlook(st, k + 1)
    if len(ol) > k:
        for e in ol[k][1]:
            if e[0] == 'hit': res[e[1]].append((e[2], e[4]))
    return res


def arrival_raw(st):
    tot = 0
    if 0 not in st['stall']: tot += sum(hit_value(st, u) * u['w'] for u in st['rings'][0]['units'])
    if adj_alive(st) and adj_phase(st['turn']) == 2: tot += ADJ_HITS[st['nstrike'] % len(ADJ_HITS)]
    return tot


def telegraph_dmg(st): return arrival_raw(st)


def start_turn(st, rng):
    hand = list(st['hand']) if 'retain' in E12 else []; drain = 0
    t = st['turn']
    for _ in range((HAND_EARLY[t - 1] if t <= len(HAND_EARLY) else HAND) - len(hand)):
        if not st['pile']:
            st['pile'] = sorted(st['discard']); st['discard'] = []
        if not st['pile']: break
        c = rng.choice(st['pile']); st['pile'].remove(c)
        if c == 'Bug': drain += BUG_DRAIN; st['use']['bugs'] += 1; continue      # M2: a Bug takes the draw, drains RAM and exhausts (never in hand or discard)
        hand.append(c)
    st['hand'] = sorted(hand)
    cache = sum(1 for sl in st['wheel'] if SL[sl['t']]['role'] == 'cache' and active(sl))
    st['ram'] = max(0, turn_ram(st['turn']) + cache + st.get('bank', 0) - drain)
    st['dealt'] = st['taken'] = st['kills'] = st['raw'] = 0; st['done'] = False; st['elog'] = []; st['tlog'] = []
    st['brace'] = [0] * SECT; st['shu'] = [0] * SECT; st['oc'] = []; st['stall'] = []; st['rider'] = 0; st['apull'] = 0; st['hold'] = 0
    st['refn'] = 0; st['refl'] = []


def turn_ram(t):
    """E10: the base RAM of turn t (RAM_EARLY on the opening turns, then the wheel's RAM)"""
    return RAM_EARLY[t - 1] if t <= len(RAM_EARLY) else WHEELS[WHEEL]['ram']


def draw_peek(st, n, extra_discard=()):
    """E10 refund draw, pure: the next n cards a refund would draw (the pile, reshuffled from the discard when empty), seeded by the fight seed,
    the turn and the draw count. Returns the list of cards (may be shorter when nothing is left to draw)."""
    pile = list(st['pile']); disc = list(st['discard']) + list(extra_discard); out = []; nd = st['ndraw']
    for _ in range(n):
        if not pile: pile = sorted(disc); disc = []
        if not pile: break
        j = random.Random(st['dseed'] * 1000003 + st['turn'] * 1009 + nd).randrange(len(pile)); nd += 1
        out.append(pile.pop(j))
    return out


def refund(st, kind, log):
    """E10: a Trigger hit killed a unit: +1 RAM this turn (REFUND 'ram') or draw 1 card ('draw'), at most REFCAP per turn"""
    if REFUND == 'off' or st['refn'] >= REFCAP: return
    st['refn'] += 1; st['use']['refunds'] += 1; card = None
    if REFUND == 'ram': st['ram'] += 1
    else:
        if not st['pile']: st['pile'] = sorted(st['discard']); st['discard'] = []
        if st['pile']:
            j = random.Random(st['dseed'] * 1000003 + st['turn'] * 1009 + st['ndraw']).randrange(len(st['pile'])); st['ndraw'] += 1
            card = st['pile'].pop(j); st['hand'] = sorted(st['hand'] + [card])
    st['refl'].append((kind, card))
    log.append(('trig_refund', kind, card))


def targets(st):
    """Strike targets: every ring unit in range that is not sealed, plus the Adjuster when it is in range"""
    out = [(d, u['s'], u) for d, u in board_units(st) if d <= RANGE and not sealed(st, d, u)]
    if adj_in_range(st):
        d, s, a = adjuster(st); out.append((d, s, a))
    return out


def find_unit(st, uid):
    if uid == 0: return adjuster(st)
    for d, r in enumerate(st['rings']):
        for u in r['units']:
            if u['id'] == uid: return d, u['s'], u
    return None


def fits(ring, u, s, ignore=None):
    occ = set()
    for v in ring['units']:
        if v['id'] != ignore: occ.update(covers(v))
    return not any(((s + i) % SECT) in occ for i in range(u['w']))


def actions(st):
    if st['done'] or status(st): return []
    acts = []; seen = set()
    for c in st['hand']:
        if c in seen or COST[c] > st['ram']: continue
        seen.add(c)
        if c == 'Nudge': acts += [(c, 1), (c, -1)]
        elif c == 'Spin2': acts += [(c, 2), (c, -2)]
        elif c == 'Spin3': acts += [(c, 3)]
        elif c == 'Swap': acts += [(c, s) for s in range(SECT)]
        elif c == 'Strike': acts += [(c, u['id']) for d, s, u in targets(st)]
        elif c == 'Stall': acts += [(c, d) for d, r in enumerate(st['rings']) if r['units'] and d not in st['stall']]
        elif c == 'Shove':
            for d, r in enumerate(st['rings']):
                if d > 1: break
                for u in r['units']:
                    if u['w'] < SECT: acts += [(c, (u['id'], dd)) for dd in (1, -1)]
        elif c == 'Pull':
            for d, r in enumerate(st['rings']):
                if d == 0: continue
                for u in r['units']:
                    if not sealed(st, d, u) and fits(st['rings'][d - 1], u, u['s']): acts.append((c, u['id']))
            if adj_alive(st) and adj_phase(st['turn']) == 0 and not st['apull']: acts.append((c, 0))
        elif c == 'Twist':
            if V3:
                if st['twr'] == (0, 0): acts += [(c, (d, x)) for d in ((2,) if 'twd' in E12 else (1, 2)) if st['rings'][d]['units'] for x in (1, -1)]
            elif st['twist'] == 0 and any(r['units'] for r in st['rings'][1:]): acts += [(c, 1), (c, -1)]
        elif c == 'Firewall':
            nxt = set((s + step(st, 0, d)) % SECT for d, r in enumerate(st['rings']) if d >= 1 for u in r['units'] for s in covers(u))
            acts += [(c, s) for s in range(SECT) if st['fw'][s] == 0 and s in nxt]
        elif c == 'Trigger':
            acts += [(c, u['id']) for d, r in enumerate(st['rings']) if d in trig_rings(st) for u in r['units'] if not sealed(st, d, u) and (RING_TRIG or u['kind'] != 'Ring')]
        elif c == 'Brace':
            acts += [(c, i) for i in range(SECT) if not st['brace'][i]]
        elif c == 'Hold':
            if not st['hold'] and any(r['units'] for r in st['rings']): acts.append((c, 0))
    return acts


def dmg_unit(st, d, u, n, src):
    """hurt + bookkeeping: a ring unit at 0 HP is removed (a Payload kill scores); the Adjuster at 0 ends the fight"""
    if u['kind'] == 'Adjuster':
        h = hurt(st, d, u, n, src)
        if u['hp'] <= 0 and h > 0: st['kills'] += 1
        return h
    h = hurt(st, d, u, n, src)
    if u['hp'] <= 0:
        st['rings'][d]['units'] = [v for v in st['rings'][d]['units'] if v['id'] != u['id']]
        if u['kind'] == 'Payload': st['kills'] += 1
    return h


def hit_slice(st, sl, dmg, whole=False):
    """a tower slice absorbs pip for pip (a shield slice survives a blocking hit at 1 when it had more than 1); the rest goes to HP"""
    if sl['hp'] <= 0 or sl['jam'] > 0 and SL[sl['t']]['role'] == 'shield':
        return 0, dmg
    if SLICE_RULE == 'chip':
        # every hit cracks the slice it lands on (-1 pip); a SHIELD slice blocks up to SHIELD_BLOCK of the hit, any other slice 1; the rest goes to your HP
        if dmg <= 0: return 0, 0
        if whole: ab = dmg
        else: ab = min(dmg, (SHIELD_BLOCK if SL[sl['t']]['role'] == 'shield' else 1) + (FW_BLOCK if sl.get('fw') == 'block' else 0))
        sl['hp'] -= 1
        return ab, dmg - ab
    ab = min(dmg, sl['hp']); hp0 = sl['hp']
    sl['hp'] -= ab
    if SHIELD_FLOOR and SL[sl['t']]['role'] == 'shield' and sl['hp'] <= 0 < ab and hp0 > 1: sl['hp'] = 1
    return ab, dmg - ab


def land_on_slice(st, u, s, v, rid=0):
    """one hit of value v from unit u at sector s onto the tower (decoy redirect, brace, rider, absorb, Worm wear, Jammer jam, thorn); returns the log tuple"""
    t = s
    if u['kind'] in ('Packet', 'Worm', 'Jammer'):
        for ns in ((s - 1) % SECT, (s + 1) % SECT):
            w = st['wheel'][slice_at(st, ns)]
            if SL[w['t']]['role'] == 'decoy' and active(w): t = ns; break
    i = slice_at(st, t); sl = st['wheel'][i]; hp_b = sl['hp']
    braced = st['brace'][i] > 0
    if braced:                         # E9 Brace: this landing is blocked entirely (no chip, no wear, no jam unless E_BRCHIP)
        st['brace'][i] = 0; v2 = 0; whole = False
        if BRACE_CHIP and sl['hp'] > 0 and v > 0: sl['hp'] -= 1
        ab, to_hp = 0, 0
    else:
        v2 = max(0, v - rid)
        whole = SHIELD_WHOLE and SL[sl['t']]['role'] == 'shield' and active(sl) and not st['shu'][i] and v2 > 0
        if whole: st['shu'][i] = 1
        ab, to_hp = hit_slice(st, sl, v2, whole)
    us = st['use']; us['landings'] += 1; us['braced'] += int(braced); us['sh_whole'] += int(not braced and whole)
    soak = 0
    if to_hp > 0 and sl['hp'] > 0 and st['soak'] is not None and (st['soak'] == 'all' or i in st['soak']):
        soak = min(to_hp, sl['hp']); to_hp -= soak; us['soak_pips'] += soak
        if st.get('fsoak', 0) > 0: st['fsoak'] -= 1; us['free_soak'] += 1    # B1 Daemon FREE SOAK: this soaked landing costs the slice nothing
        else: sl['hp'] -= soak      # E9 soak: each pip past the block chips the slice instead of your HP
    extra = 0
    if u['kind'] == 'Worm' and sl['hp'] > 0 and not braced:
        extra = min(sl['hp'], UNIT['Worm']['wear']); sl['hp'] -= extra
    if u['kind'] == 'Jammer' and not braced: sl['jam'] = 2
    st['hp'] -= to_hp; st['taken'] += to_hp; st['raw'] += v
    thorn = SL[sl['t']].get('thorn', 0); thorn_h = 0
    if thorn and ab > 0 and u['hp'] > 0:
        thorn_h = min(thorn, u['hp']); u['hp'] -= thorn_h; st['dealt'] += thorn_h
        if u['kind'] == 'Adjuster' and u['hp'] <= 0: st['kills'] += 1
    return ('hit', s, u['kind'], t, v, (v - v2), ab, to_hp, extra, sl['t'], hp_b, sl['hp'], thorn_h, rid, u['id'], soak, int(braced))


# ---------------- Trigger: forced early resolution ----------------
def trigger_preview(st, uid):
    """analytic path of a Trigger on unit uid, WITHOUT touching st (what the UI draws). One entry per covered sector, in sector order:
    ('unit', sector, depth, target id, target kind, pips removed, hp_before, hp_after, shield_before, shield_after) or ('tower', sector, slice index, hit).
    A target killed by an earlier sector's hit is gone for the later sectors (that hit travels on inward)."""
    d0, _, u = find_unit(st, uid)
    v0 = unit_hit(u); hp = {}; sh = {}; out = []
    nref = 0 if REFUND == 'off' else max(0, REFCAP - st['refn']); cards = draw_peek(st, nref, ('Trigger',)) if REFUND == 'draw' else []; kref = 0
    for s in covers(u):
        v = v0; dstart = d0 - 1
        while True:
            tgt = None
            for d in range(dstart, -1, -1):
                for x in st['rings'][d]['units']:
                    if s in covers(x) and hp.get(x['id'], x['hp']) > 0: tgt = (d, x); break
                if tgt: break
            if not tgt:
                out.append(('tower', s, slice_at(st, s), v)); break
            d, x = tgt; h0 = hp.get(x['id'], x['hp']); s0 = sh.get(x['id'], x['sh'])
            df = defense(st, x, d)
            if df == 'shield' and s0 == 0: df = 'plain'
            ds, rest = absorb(df, s0, v); dh = min(h0, rest)
            hp[x['id']] = h0 - dh; sh[x['id']] = s0 - ds
            out.append(('unit', s, d, x['id'], x['kind'], ds + dh, h0, h0 - dh, s0, s0 - ds))
            if h0 - dh == 0 and kref < nref:        # E10 refund: a Trigger kill pays +1 RAM or 1 card (up to REFCAP per turn)
                out.append(('refund', x['kind'], (cards[kref] if kref < len(cards) else None) if REFUND == 'draw' else None)); kref += 1
            left = rest - dh
            if not (OVERKILL and h0 - dh == 0 and left > 0 and df != 'sealed'): break
            v = left; dstart = d - 1
    return out


def tlog_as_preview(got):
    """Trigger log entries in trigger_preview's format (unit hits, tower hits, E10 refunds)"""
    out = []
    for e in got:
        if e[0] == 'trig_unit': out.append(('unit',) + e[1:])
        elif e[0] == 'trig_tower': out.append(('tower', e[1], e[2], e[3]))
        elif e[0] == 'trig_refund': out.append(('refund', e[1], e[2]))
    return out


def do_trigger(st, uid, log):
    """resolve unit uid NOW: per covered sector its hit strikes the first inner unit in that sector, else the tower slice; the unit is consumed"""
    d0, _, u = find_unit(st, uid)
    v = unit_hit(u)
    st['rings'][d0]['units'] = [x for x in st['rings'][d0]['units'] if x['id'] != uid]
    us = st['use']; us['trig_n'] += 1; any_hit = False; tw = uid in st['twl']
    v0 = v
    for s in covers(u):
        v = v0; dstart = d0 - 1
        while True:
            tgt = None
            for d in range(dstart, -1, -1):
                c = cells(st['rings'][d])[s]
                if c: tgt = (d, c); break
            if not tgt:
                log.append(('trig_tower', s, slice_at(st, s), v, land_on_slice(st, u, s, v))); break
            d, x = tgt; h0 = x['hp']; s0 = x['sh']; df = defense(st, x, d)
            us['trig_' + UNIT[x['kind']]['defense']] += 1
            r_ = dmg_unit(st, d, x, v, 'trig'); st['interf'] += 1; any_hit = True; tw = tw or x['id'] in st['twl']
            log.append(('trig_unit', s, d, x['id'], x['kind'], r_, h0, x['hp'], s0, x['sh']))
            if x['hp'] <= 0:
                us['trig_kill'] += 1; refund(st, x['kind'], log)
            left = max(0, v - (ARMOR if df == 'armor' else 0)) - r_
            if not (OVERKILL and x['hp'] <= 0 and left > 0 and df != 'sealed'): break
            v = left; dstart = d - 1
    if any_hit:
        us['trig_hit'] += 1
        if tw: us['trig_twist'] += 1


def apply(st, a):
    c, arg = a
    st['hand'].remove(c); st['ram'] -= COST[c]; st['discard'].append(c)
    if c in ('Nudge', 'Spin2', 'Spin3'): st['rot'] = (st['rot'] + arg) % SECT; st['rider'] = 1
    elif c == 'Swap':
        i, j = slice_at(st, arg), slice_at(st, (arg + 1) % SECT)
        st['wheel'][i], st['wheel'][j] = st['wheel'][j], st['wheel'][i]; st['oc'] = []
    elif c == 'Strike':
        d, s, u = find_unit(st, arg)
        st['use']['strike_adj' if arg == 0 else 'strike_' + UNIT[u['kind']]['defense']] += 1
        dmg_unit(st, d, u, STRIKE_DMG, 'strike')
    elif c == 'Stall': st['stall'].append(arg)
    elif c == 'Shove':
        uid, dd = arg; d, s, u = find_unit(st, uid); ring = st['rings'][d]; t = (s + dd) % SECT
        if fits(ring, u, t, ignore=uid): u['s'] = t
        else:          # bumps a neighbour: both take COLLIDE (through their defenses) and stay put
            occ = set(covers(dict(u, s=t))) - set(covers(u))
            v = next(x for x in ring['units'] if x['id'] != uid and set(covers(x)) & occ)
            for x in (u, v):
                hurt(st, d, x, COLLIDE, 'bump')
                if x['hp'] <= 0 and x['kind'] == 'Payload': st['kills'] += 1
            ring['units'] = [x for x in ring['units'] if x['hp'] > 0]
    elif c == 'Pull':
        if arg == 0: st['apull'] = 1
        else:
            d, s, u = find_unit(st, arg)
            st['rings'][d]['units'] = [x for x in st['rings'][d]['units'] if x['id'] != arg]; st['rings'][d - 1]['units'].append(u)
            if st['rings'][d - 1]['wave'] < 0: st['rings'][d - 1]['wave'] = st['rings'][d]['wave']
    elif c == 'Twist':
        if V3: st['twr'] = arg
        else: st['twist'] = arg
    elif c == 'Firewall': st['fw'][arg] = FW_UNITS
    elif c == 'Trigger': do_trigger(st, arg, st['tlog'])
    elif c == 'Hold': st['hold'] = 1
    elif c == 'Brace': st['brace'][arg] = 1          # arg = slice index (the tower slice, wherever it faces at END TURN)


def soak_slices(st):
    """slice indices that would soak at least one pip at this END TURN if every slice soaked"""
    if SOAK == 'off' or st['done'] or status(st): return []
    s2 = clone(st); end_turn(s2, 'all')
    return sorted(set(slice_at(st, e[3]) for e in s2['elog'] if e[0] == 'hit' and e[15] > 0))


def printed_next(st):
    """the printed step for the end of next turn (next turn's step unless this END TURN sets it); a Hold this turn is counted"""
    return st['rsched'][st['turn'] - 1] if st.get('hold') else st['rsched'][st['turn']]


def set_choices(st):
    """E12 'set': the values this END TURN may give next turn's step instead of the printed one ([] = nothing to set)"""
    if 'set' not in E12 or st['done'] or status(st): return []
    if not any(r['units'] for r in st['rings'][1:]) and st['nfut'] >= len(st['lineup']): return []
    p = printed_next(st)
    return [x for x in SET_STEPS if x != p]


def end_options(st):
    """END TURN options = the soak choice, x (E12 'set') the step for next turn. A soak option is None, 'all' or a tuple of slice indices;
    a set option is ('set', soak option, step). The plain soak options keep the printed step."""
    base = _soak_options(st)
    xs = set_choices(st)
    return base + [('set', o, x) for o in base for x in xs]


def split_opt(opt):
    """END TURN option -> (soak option, set step or None)"""
    if isinstance(opt, tuple) and opt and opt[0] == 'set': return opt[1], opt[2]
    return opt, None


def set_choices_after(st_after):
    """the set_choices of the END TURN that produced st_after with a plain soak option (planner fast path; the selftest checks both agree)"""
    if 'set' not in E12 or status(st_after) or not st_after['done'] or st_after.get('setx') is not None: return []
    if not any(r['units'] for r in st_after['rings']) and st_after['nfut'] >= len(st_after['lineup']): return []
    p = st_after['rsched'][st_after['turn'] - 1]
    return [x for x in SET_STEPS if x != p]


def set_variants(st_after, xs):
    """E12 fast path for the planners: from the state after END TURN with soak option o, the states END TURN with ('set', o, x) gives
    (only next turn's step differs; the selftest checks this equals end_turn)"""
    out = []
    for x in xs:
        s2 = clone(st_after); s2['rsched'] = list(s2['rsched']); s2['rsched'][s2['turn'] - 1] = x; s2['setx'] = x; out.append((x, s2))
    return out


def _soak_options(st):
    if SOAK == 'off': return [None]
    r = soak_slices(st)
    if not r: return [None]
    if SOAK == 'stance': return [None, 'all']
    if len(r) <= SOAK_MAX:
        out = [None]
        for m in range(1, 1 << len(r)): out.append(tuple(x for j, x in enumerate(r) if m >> j & 1))
        return out
    return [None, tuple(r)] + [(x,) for x in r]


def nearest(st, s):
    if adj_in_range(st):
        ad, asec, a = adjuster(st)
        if asec == s: return ad, a
    for d in range(RANGE + 1):
        u = cells(st['rings'][d])[s]
        if u: return d, u
    return None, None


def rider_sector(st):
    best = None; bs = None
    c0 = cells(st['rings'][0])
    for s in range(SECT):
        v = 0; u = c0[s]
        if u and 0 not in st['stall']: v += hit_value(st, u)
        if adj_alive(st) and adj_phase(st['turn']) == 2 and st['sched'][st['nstrike']] == s: v += ADJ_HITS[st['nstrike'] % len(ADJ_HITS)]
        if v > 0 and (best is None or v > best): best = v; bs = s
    return bs


def end_turn(st, opt):
    opt, setx = split_opt(opt)
    st['elog'] = []; st['soak'] = opt
    if status(st):
        st['done'] = True; return
    log = st['elog']; us = st['use']
    # 1. wheel fires, sector 0..5: each gun shot is 1 (TURRET 1 shot, BURST 2), at the nearest unit in its sector; armor / ward / seal / shield apply
    for s in range(SECT):
        i = slice_at(st, s); sl = st['wheel'][i]; role = SL[sl['t']]['role']
        if not active(sl) or role not in ('turret', 'burst'): continue
        shots = (SL[sl['t']]['shots'] + (FW_SHOT if sl.get('fw') == 'shot' else 0)) * (2 if i in st['oc'] else 1)
        if sl.get('fw') == 'shot': us['fw_shots'] += FW_SHOT
        for _ in range(shots):
            d, u = nearest(st, s)
            if u is None: log.append(('fire', s, sl['t'], None, 0, d, None)); continue
            kind = u['kind']; uid = u['id']; df = defense(st, u, d); sh0 = u['sh']
            h = dmg_unit(st, d, u, SHOT, 'gun'); log.append(('fire', s, sl['t'], kind, h, d, uid))
            us['gun_shots'] += 1
            if df == 'sealed': us['gun_sealed'] += 1
            elif h == 0: us['gun_blocked'] += 1
            elif u['sh'] < sh0: us['gun_shield'] += 1
            if adj_down(st): break
        if adj_down(st): break
    if adj_down(st):
        st['turn'] += 1; st['done'] = True; st['carry'] = lost(st); return
    # 2. REPAIR slices mend the most hurt other slice
    for s in range(SECT):
        i = slice_at(st, s); sl = st['wheel'][i]
        if SL[sl['t']]['role'] == 'repair' and active(sl):
            cand = [(w['hp'], k) for k, w in enumerate(st['wheel']) if k != i and 0 < w['hp'] < w['mx']]
            if cand:
                _, k = min(cand); w = st['wheel'][k]; h = min(REPAIR_HEAL, w['mx'] - w['hp']); w['hp'] += h
                log.append(('repair', s, sector_of(st, k), h))
    # 3. ring 0 lands (a wide unit on every slice it covers) + the Adjuster's strike, sector 0..5
    rs = rider_sector(st) if st['rider'] else None
    strike = adj_alive(st) and adj_phase(st['turn']) == 2
    c0 = cells(st['rings'][0]) if 0 not in st['stall'] else [None] * SECT
    for s in range(SECT):
        evs = []
        if c0[s]: evs.append(c0[s])
        if strike and st['sched'][st['nstrike']] == s: evs.append(st['adj'])
        for u in evs:
            log.append(land_on_slice(st, u, s, hit_value(st, u), RIDER if rs == s else 0))
    if 0 not in st['stall']: st['rings'][0]['units'] = []
    if adj_phase(st['turn']) == 2: st['nstrike'] += 1
    for sl in st['wheel']:
        if sl['jam'] > 0: sl['jam'] -= 1
    # 4. rings advance one ring inward and turn by the shared printed step (V3: the twisted ring +/-1 extra); units that travel unhit grow +1;
    #    an unhit shield regrows SHIELD_REGEN; Firewall sectors burn units entering them; the next wave enters ring 2
    newr = [None] * NRING; twl = []
    for d, r in enumerate(st['rings']):
        if not r['units']: continue
        if d == 0 and 0 not in st['stall']: continue
        t = d if d in st['stall'] else d - 1
        if newr[t] is not None: t = d
        moved = t != d
        if moved or (QTURN and d not in st['stall']):
            x = step(st, 0, d)
            for u in r['units']: u['s'] = (u['s'] + x) % SECT
            if V3 and st['twr'] != (0, 0) and st['twr'][0] == d: twl += [u['id'] for u in r['units']]
        if moved or d in st['stall']:
            for u in r['units']:
                if u['h'] and 'tag' in E12: u['tag'] = 1
                if not u['h'] and not u.get('tag'):
                    if u['kind'] != 'Ring' or RING_GROW: u['g'] += GROW
                    if SHIELD_REGEN: u['sh'] = min(u['shmx'], u['sh'] + SHIELD_REGEN)
                u['h'] = 0
        newr[t] = r
        if moved:
            for u in sorted(r['units'], key=lambda q: (q['s'], q['id'])):
                for s in covers(u):
                    if st['fw'][s] > 0 and u['hp'] > 0:
                        st['fw'][s] -= 1
                        h = hurt(st, t, u, FW_DMG, 'fw')
                        log.append(('fw', s, u['kind'], h, u['hp'] <= 0))
                        if u['hp'] <= 0 and u['kind'] == 'Payload': st['kills'] += 1
            r['units'] = [u for u in r['units'] if u['hp'] > 0]
    if newr[NRING - 1] is None and st['nfut'] < len(st['lineup']):
        newr[NRING - 1] = enter_wave(st, st['nfut']); st['nfut'] += 1
    for d in range(NRING):
        if newr[d] is None: newr[d] = dict(units=[], wave=-1)
        for u in newr[d]['units']: u['h'] = 0
    st['rings'] = newr; st['twl'] = tuple(twl)
    if st['hold']: t_ = st['turn'] - 1; st['rsched'] = st['rsched'][:t_] + [0] + st['rsched'][t_:]
    st['hold'] = 0
    if setx is not None: st['rsched'] = list(st['rsched']); st['rsched'][st['turn']] = setx      # E12 'set': next turn's step (index = next turn - 1)
    st['setx'] = setx
    st['twp'] = st['twr'][1] if (st['twr'][0] == 2 and twdelay(2)) else 0                  # E12 'twd': the Twist on ring +2 turns ring +1 next turn
    st['twist'] = 0; st['twr'] = (0, 0); st['turn'] += 1; st['ablock'] = 0; st['brace'] = [0] * SECT; st['shu'] = [0] * SECT; st['soak'] = None; st['oc'] = []; st['stall'] = []; st['rider'] = 0; st['apull'] = 0
    if 'retain' in E12:
        keep = st['hand'][:RETAIN]; st['discard'] += st['hand'][RETAIN:]; st['hand'] = keep
    else:
        st['discard'] += st['hand']; st['hand'] = []
    st['bank'] = min(BANK, st['ram'])
    st['done'] = True; st['carry'] = lost(st)


def lost(st): return sum(sl['mx'] - sl['hp'] for sl in st['wheel'])
def pool(st): return sum(sl['hp'] for sl in st['wheel'])
def lineup_spent(st): return st['nfut'] >= len(st['lineup']) and not any(r['units'] for r in st['rings'])


def status(st):
    if st['hp'] <= 0: return 'lose'
    if adj_down(st): return 'win'
    if lineup_spent(st): return 'win'
    return None


def challenge_state(st, name, final=False):
    """'met' | 'failed' | 'open' (live state of one star challenge); final=True forces met / failed"""
    s_ = status(st); over = s_ is not None or final; won = s_ == 'win'
    if name == 'scrap':
        if sum(1 for sl in st['wheel'] if sl['hp'] <= 0) > STAR_SCRAP: return 'failed'
        return ('met' if won else 'failed') if over else 'open'
    if name == 'card':
        if st['interf'] >= STAR_CARD: return 'met' if (won or not over) else 'failed'
        return 'failed' if over else 'open'
    if name == 'daemon':
        if adj_down(st): return 'met'
        return 'failed' if over else 'open'
    if name == 'clean':
        if st['hp0'] - st['hp'] > STAR_CLEAN: return 'failed'
        return ('met' if won else 'failed') if over else 'open'


def stars(st):
    """the win star (its own reward) + 1 per drawn challenge met; 0 on a loss"""
    if status(st) != 'win': return 0
    return 1 + sum(1 for c in st['challenges'] if challenge_state(st, c, True) == 'met')


def key(st):
    """state identity for plan pruning: discard order does not matter (the pile is rebuilt sorted), so it is sorted here (duplicate end states merge)"""
    return (tuple(st['hand']), st['rot'], tuple((s['t'], s['hp'], s['jam']) for s in st['wheel']),
            tuple(tuple(sorted((u['id'], u['hp'], u['sh'], u['g'], u['s'], u.get('tag', 0)) for u in r['units'])) for r in st['rings']),
            tuple(st['brace']), tuple(st['shu']), tuple(st['oc']), tuple(st['stall']), tuple(st['fw']), st['twist'], st['apull'], st['hp'], st['turn'], st['ram'], st['twr'],
            tuple(st['pile']), tuple(sorted(st['discard'])), st['dealt'], st['taken'], st['kills'], st['done'], st['adj']['hp'], st['rider'], st['nstrike'],
            st['interf'], st['nfut'], st['hold'], tuple(st['rsched'][st['turn'] - 1:st['turn'] + 2]), st['refn'], st['ndraw'], st.get('twp', 0), st.get('fsoak', 0))


def setup(st):
    v = st['ram'] + 0.4 * sum(sl['hp'] for sl in st['wheel'])
    if st['done'] and status(st) is None:
        cov = 0
        for s, cell in enumerate(landing(st, 0)):
            sl = st['wheel'][slice_at(st, s)]
            if SL[sl['t']]['role'] == 'shield' and sl['hp'] > 0 and sl['jam'] == 0:
                cov += min(sum(h for _, h in cell), sl['hp'])
        v += 0.25 * cov
        if adj_alive(st):
            d, sec = adj_cell(st)
            if d <= ADJ_RANGE:
                sl = st['wheel'][slice_at(st, sec)]
                if SL[sl['t']]['role'] == 'burst' and active(sl): v += 1.0
    return v


# chase term for the star census (a policy that weights one challenge, E_CHASE = scrap|card|daemon|heat); empty = the plain score
CHASE = E('E_CHASE', ''); CHW = float(E('E_CHW', 1.0))


def chase(st):
    if CHASE == 'scrap': return -15.0 * CHW * min(STAR_SCRAP + 1, sum(1 for sl in st['wheel'] if sl['hp'] <= 0))
    if CHASE == 'card': return 12.0 * CHW * min(st['interf'], STAR_CARD)
    if CHASE == 'daemon': return -9.0 * CHW * st['adj']['hp']
    if CHASE == 'clean': return -4.0 * CHW * max(0, st['hp0'] - st['hp'] - STAR_CLEAN)
    return 0.0


class G: pass


g = G()
for n_ in ['new', 'start_turn', 'actions', 'apply', 'end_options', 'end_turn', 'key', 'setup', 'status', 'telegraph_dmg', 'pool', 'chase']:
    setattr(g, n_, globals()[n_])
g.MAXHP = MAXHP; g.TURN_CAP = TURN_CAP; g.WAVE_CARDS = WAVE_CARDS; g.TOWER_CARDS = TOWER_CARDS
census.GAMES['E'] = g


# ---------------- preview ----------------
def preview(st, opt=None):
    s2 = clone(st); end_turn(s2, opt)
    return dict(dealt=s2['dealt'], taken=s2['taken'], kills=s2['kills'], raw=s2['raw'], hp=s2['hp'],
                wheel=tuple((w['hp'], w['jam']) for w in s2['wheel']), log=list(s2['elog']), after=s2,
                slost=pool(st) - pool(s2), ahp=adj_hp(s2))


def cost_line(pv):
    n = pv['slost']
    return n, (n + REPAIR_HEAL - 1) // REPAIR_HEAL if n > 0 else 0


def log_accounts(pre, post, lg):
    """True when the end-turn log alone reproduces player HP, Adjuster HP, each slice's HP and dealt"""
    hits = [e for e in lg if e[0] == 'hit'] + [e[4] for e in lg if e[0] == 'trig_tower']
    hp = sum(e[7] for e in hits)
    if hp != pre['hp'] - post['hp']: return False
    ah = sum(e[4] for e in lg if e[0] == 'fire' and e[3] == 'Adjuster') + sum(e[12] for e in hits if e[2] == 'Adjuster')
    if ah != pre['adj']['hp'] - post['adj']['hp']: return False
    w = [x['hp'] for x in pre['wheel']]
    for e in lg:
        if e[0] == 'repair': w[slice_at(pre, e[2])] += e[3]
    for e in hits: w[slice_at(pre, e[3])] += e[11] - e[10]
    if w != [x['hp'] for x in post['wheel']]: return False
    dl = sum(e[4] for e in lg if e[0] == 'fire') + sum(e[3] for e in lg if e[0] == 'fw') + sum(e[12] for e in hits) + sum(e[5] for e in lg if e[0] == 'trig_unit')
    return dl == post['dealt'] - pre['dealt']


def board_pips(st):
    """(max count on any one unit [HP segments, shield pips or chevrons], total pips on the board: unit HP + shield + chevrons x width, tower slice HP, Adjuster HP)"""
    mx = 0; tot = 0
    for d, u in board_units(st):
        hv = unit_hit(u); mx = max(mx, u['hp'], u['sh'], hv); tot += u['hp'] + u['sh'] + hv * u['w']
    tot += sum(sl['hp'] for sl in st['wheel']) + (st['adj']['hp'] if adj_alive(st) else 0)
    return mx, tot


def quick(n=40):
    fs = [census.play_fight(('E', s, 'greedy', 0)) for s in range(1, n + 1)]
    tt = sum(f['nturns'] for f in fs)
    tk = sum(t['taken'] for f in fs for t in f['turns']) / tt / MAXHP
    print('greedy win', sum(f['win'] for f in fs), '/', n, 'turns', round(tt / n, 2), 'hp lost', round(sum(MAXHP - max(0, f['hp']) for f in fs) / n, 1),
          'taken/turn/maxHP', round(tk, 3), 'Trigger share', round(sum(1 for f in fs for t in f['turns'] if 'Trigger' in t['cards']) / tt, 2), flush=True)


# ---------------- selftests ----------------
def selftest(nturns=300):
    """random legal turns on both wheels: preview == resolve (+ log accounts), rim landing == arrival raw"""
    global WHEEL
    rr = random.Random(99); done = 0; bad = 0; seed = 0; land_checks = land_bad = 0; log_bad = 0; ntw = 0
    wheels = list(WHEELS)
    while done < nturns:
        seed += 1
        WHEEL = wheels[seed % len(wheels)]
        st = new(seed); rng = random.Random(seed)
        for _ in range(TURN_CAP):
            start_turn(st, rng)
            for _ in range(rr.randrange(0, 5)):
                acts = actions(st)
                if seed % 2 == 0: acts = [a for a in acts if a[0] not in WAVE_CARDS]
                if seed % 4 == 1:                       # V3: prefer a Twist when one is legal (preview == resolve with a one-ring twist)
                    tw = [a for a in acts if a[0] == 'Twist']
                    if tw: acts = tw; ntw += 1
                if not acts: break
                apply(st, rr.choice(acts))
            if seed % 3 == 0 and not status(st):
                land_checks += 1; lp = landing(st, 0); pv0 = preview(st)
                if sorted((s_, k_, h_) for s_, cell in enumerate(lp) for k_, h_ in cell) != sorted((e[1], e[2], e[4]) for e in pv0['log'] if e[0] == 'hit'): land_bad += 1
            pv = preview(st); hp0 = st['hp']; pre = clone(st); t0 = st['taken']
            end_turn(st, None)
            ok = (pv['dealt'], pv['taken'], pv['kills'], pv['raw'], pv['hp']) == (st['dealt'], st['taken'], st['kills'], st['raw'], st['hp']) \
                and pv['wheel'] == tuple((w['hp'], w['jam']) for w in st['wheel']) and pv['log'] == st['elog']
            if st['hp'] != hp0 - (st['taken'] - t0): ok = False
            if not log_accounts(pre, st, st['elog']): log_bad += 1; ok = False
            done += 1
            if not ok: bad += 1
            if status(st): break
    print(f'selftest: {done} turns ({ntw} with a V3 Twist), preview==resolve mismatches {bad} (log accounting failures {log_bad}); '
          f'rim-preview (after guns)==landing checks {land_checks}, mismatches {land_bad}')
    WHEEL = E('E_WHEEL', 'Breaker')
    return bad == 0 and land_bad == 0


def selftest_e7():
    """E7 checks carried over: Trigger preview == resolve; wide-unit landing covers its sectors; lineup spent == win; shared rotation; stars; Hold; ward"""
    ok = True; msgs = []
    n_tr = 0; n_tower = 0; n_unit = 0
    for seed in range(1, 81):
        st = new(seed); rng = random.Random(seed)
        for _ in range(4):
            start_turn(st, rng)
            st['hand'] = sorted(st['hand'] + ['Trigger']); st['ram'] = 9
            for a in [a for a in actions(st) if a[0] == 'Trigger']:
                k0 = key(st); pv = trigger_preview(st, a[1])
                if key(st) != k0: ok = False; msgs.append('trigger preview mutated')
                s2 = clone(st); tl0 = len(s2['tlog']); hp0 = s2['hp']; w = find_unit(s2, a[1])[2]['w']
                apply(s2, a); got = s2['tlog'][tl0:]
                conv = tlog_as_preview(got); got = [e for e in got if e[0] != 'trig_refund']
                if conv != pv: ok = False; msgs.append(f'trigger preview != resolve seed {seed}: {pv} vs {conv}')
                if len(set(e[1] for e in got)) != w or (not OVERKILL and len(got) != w): ok = False; msgs.append('trigger sector count')
                if find_unit(s2, a[1]) is not None: ok = False; msgs.append('triggered unit not consumed')
                if hp0 - s2['hp'] != sum(e[4][7] for e in got if e[0] == 'trig_tower'): ok = False; msgs.append('trigger tower hp')
                if s2['interf'] - st['interf'] != sum(1 for e in got if e[0] == 'trig_unit'): ok = False; msgs.append('interference count')
                n_tr += 1; n_tower += sum(1 for e in got if e[0] == 'trig_tower'); n_unit += sum(1 for e in got if e[0] == 'trig_unit')
            end_turn(st, None); st['hp'] = 999
            if status(st): break
    st = new(1); start_turn(st, random.Random(1))
    st['rings'] = [dict(units=[], wave=-1), dict(units=[mk_unit(50, 'Packet', 1, 3)], wave=0), dict(units=[mk_unit(51, 'Packet', 2, 3)], wave=1)]
    st['hand'] = ['Trigger']; st['ram'] = 3; v = unit_hit(st['rings'][2]['units'][0])
    pv = trigger_preview(st, 51); apply(st, ('Trigger', 51))
    if [e[0] for e in pv] != ['unit', 'tower'] or pv[0][1] != 3 or pv[0][3] != 50 or pv[1][1] != 4: ok = False; msgs.append(f'hand path {pv}')
    if (find_unit(st, 50) is None) != (v >= unit_hp('Packet', 1)): ok = False; msgs.append('hand path kill')
    n_wide = 0
    for seed in range(1, 41):
        st = new(seed); rng = random.Random(seed)
        st['wheel'] = [dict(t='SHIELD', hp=4, mx=4, jam=0) for _ in range(SECT)]       # no guns: nothing is shot before it lands
        for _ in range(TURN_CAP):
            start_turn(st, rng); st['hand'] = []
            for sl in st['wheel']: sl['hp'] = sl['mx']
            want = {}
            for u in st['rings'][0]['units']:
                for s in covers(u): want[s] = u['kind']
            pre_land = landing(st, 0)
            end_turn(st, None)
            got = {e[1]: e[2] for e in st['elog'] if e[0] == 'hit' and e[2] != 'Adjuster'}
            if got != want: ok = False; msgs.append(f'wide landing seed {seed} {sorted(got)} != {sorted(want)}')
            for s in want:
                if not any(k == want[s] for k, _ in pre_land[s]): ok = False; msgs.append('rim preview misses a covered sector')
            n_wide += len(want)
            st['hp'] = 999
            if status(st): break
    n_fate = 0; n_dies = 0
    for seed in range(1, 41):
        st = new(seed); rng = random.Random(seed)
        for _ in range(seed % 3):
            start_turn(st, rng); st['hand'] = []; end_turn(st, None)
        start_turn(st, rng); st['hand'] = []; st['hp'] = 10 ** 6
        printed = fate(st); actual = {}
        for k in range(NRING + 1):
            if status(st): break
            before = {u['id'] for _, u in board_units(st)}
            end_turn(st, None); lg = st['elog']
            for uid in before - {u['id'] for _, u in board_units(st)}:
                hits = [(e[1], e[9], e[4], e[7]) for e in lg if e[0] == 'hit' and e[14] == uid]
                actual[uid] = ('lands', k, hits) if hits else ('dies', k)
            start_turn(st, rng); st['hand'] = []
        for uid, f in printed.items():
            if f[0] == 'waits': continue
            n_fate += 1; n_dies += f[0] == 'dies'
            if actual.get(uid) != f: ok = False; msgs.append(f'fate seed {seed} uid {uid}: printed {f} actual {actual.get(uid)}')
    # Hold: this turn's printed step becomes 0 and the rest of the schedule shifts one turn later
    n_hold = 0
    for seed in range(1, 21):
        st = new(seed); rng = random.Random(seed); start_turn(st, rng); b0 = schedule(st)
        st['hand'] = ['Hold']; st['ram'] = 3
        if ('Hold', 0) not in actions(st): continue
        apply(st, ('Hold', 0))
        if schedule(st) != [0, b0[0], b0[1]]: ok = False; msgs.append('hold schedule')
        want = {u['id']: arrival_sector(st, d, u['s']) for d, u in board_units(st) if d == 1}
        end_turn(st, None); st['hp'] = 999; start_turn(st, rng)
        if schedule(st)[:2] != [b0[0], b0[1]]: ok = False; msgs.append('hold shift')
        for u in st['rings'][0]['units']:
            if u['id'] in want and want[u['id']] != u['s']: ok = False; msgs.append('hold arrival')
        n_hold += 1
    n_ln = 0
    for seed in range(1, 41):
        st = new(seed); rng = random.Random(seed); st['adj']['hp'] = 10 ** 6; st['adj']['mx'] = 10 ** 6
        last = None
        for t in range(TURN_CAP + 3):
            start_turn(st, rng); st['hand'] = []; st['hp'] = 10 ** 6
            end_turn(st, None)
            if status(st) == 'win':
                if not lineup_spent(st): ok = False; msgs.append('win before lineup spent')
                last = st['turn'] - 1; break
            if lineup_spent(st): ok = False; msgs.append('lineup spent but no win')
        if last is None or last > len(st['lineup']) + 1: ok = False; msgs.append(f'fight length seed {seed}: {last}')
        n_ln += 1
    # shared rotation: a unit in ring d arrives at anchor + the next d printed steps (V3: + the Twist on the twisted ring only)
    n_rot = 0
    for seed in range(1, 31):
        for tw in ((0, (1, 1), (1, -1), (2, 1), (2, -1)) if V3 else (0, 1, -1)):
            st = new(seed); rng = random.Random(seed); start_turn(st, rng)
            if tw:
                st['hand'] = ['Twist']; st['ram'] = 9
                if ('Twist', tw) not in actions(st): continue
                apply(st, ('Twist', tw))
            want = {u['id']: (d, arrival_sector(st, d, u['s'])) for d, u in board_units(st)}
            for k in range(NRING):
                if k: end_turn(st, None); st['hp'] = 999; start_turn(st, rng); st['hand'] = []
                for u in st['rings'][0]['units']:
                    if u['id'] in want and want[u['id']][0] == k and want[u['id']][1] != u['s']: ok = False; msgs.append(f'arrival seed {seed} tw {tw}')
            n_rot += 1
    st = new(3); st['adj']['hp'] = 0
    if stars(st) != 1 + sum(1 for c in st['challenges'] if challenge_state(st, c, True) == 'met'): ok = False; msgs.append('stars')
    if challenge_state(st, 'daemon', True) != 'met': ok = False; msgs.append('daemon star')
    st = new(3); st['hp'] = 0
    if stars(st) != 0: ok = False; msgs.append('stars on loss')
    # ward: a Strike on a unit covering the Adjuster's sector deals WARD less (on top of armor; then shield pips, then HP)
    n_wd = 0
    for seed in range(1, 41):
        st = new(seed); rng = random.Random(seed); start_turn(st, rng)
        asec = adj_cell(st)[1]
        for d, u in board_units(st):
            s2 = clone(st); s2['hand'] = ['Strike']; s2['ram'] = 3
            if ('Strike', u['id']) not in actions(s2): continue
            h0 = u['hp'] + u['sh']; apply(s2, ('Strike', u['id'])); f = find_unit(s2, u['id']); h1 = (f[2]['hp'] + f[2]['sh']) if f else 0
            n = max(0, STRIKE_DMG - (WARD if asec in covers(u) else 0) - (ARMOR if UNIT[u['kind']]['defense'] == 'armor' else 0))
            if h0 - h1 != min(h0, n): ok = False; msgs.append(f'ward strike seed {seed}')
            n_wd += 1
    st = new(1); start_turn(st, random.Random(1)); st['wheel'] = [dict(t='SHIELD', hp=4, mx=4, jam=0) for _ in range(SECT)]
    st['rings'] = [dict(units=[mk_unit(60, 'Ring', 6, 2)], wave=0), dict(units=[mk_unit(61, 'Packet', 1, 5)], wave=1), dict(units=[], wave=-1)]
    tp = trigger_preview(st, 61)
    if [e[0] for e in tp] != ['unit'] or tp[0][3] != 60: ok = False; msgs.append(f'trigger into ring {tp}')
    s2 = clone(st); s2['hand'] = []; end_turn(s2, None)
    if sorted(e[1] for e in s2['elog'] if e[0] == 'hit' and e[2] == 'Ring') != list(range(SECT)): ok = False; msgs.append('ring landing')
    print(f'selftest E7 carry-over: Trigger preview==resolve {n_tr} triggers ({n_unit} unit hits, {n_tower} tower hits); wide landing sectors {n_wide}; '
          f'lineup-spent==win {n_ln} fights; rotation {n_rot}; hold {n_hold}; ward strikes {n_wd}; outcome forecast {n_fate} units ({n_dies} printed as shot dead); '
          f'problems: {msgs[:4] if msgs else "none"}')
    return ok


def selftest_e8():
    """E8: the sealed Ring; armor against a gun shot; shield order; preview == resolve with a V3 Twist; pip ranges"""
    ok = True; msgs = []
    ring_def = UNIT['Ring']['defense']; UNIT['Ring']['defense'] = 'sealed'      # E9 drops the seal by default; test it as a knob
    try:
        return _selftest_e8(ok, msgs)
    finally:
        UNIT['Ring']['defense'] = ring_def


def _selftest_e8(ok, msgs):
    guns = lambda: [dict(t='BURST', hp=SL['BURST']['hp'], mx=SL['BURST']['hp'], jam=0) for _ in range(SECT)]
    # (1) sealed Ring on ring +2: no gun shot, Strike, Trigger or Pull reaches it; from ring +1 inward it takes damage as normal
    st = new(2); start_turn(st, random.Random(2))
    st['wheel'] = guns(); st['rings'] = [dict(units=[], wave=-1), dict(units=[], wave=-1), dict(units=[mk_unit(70, 'Ring', 6, 0)], wave=5)]
    st['adj']['hp'] = 10 ** 6; st['adj']['mx'] = 10 ** 6
    st['hand'] = ['Pull', 'Strike', 'Trigger']; st['ram'] = 9
    if any(a[1] == 70 for a in actions(st)): ok = False; msgs.append('sealed Ring is targetable')
    if defense(st, st['rings'][2]['units'][0], 2) != 'sealed': ok = False; msgs.append('Ring not sealed on +2')
    hp0 = st['rings'][2]['units'][0]['hp']; s2 = clone(st); s2['hand'] = []; end_turn(s2, None)
    r_ = find_unit(s2, 70)
    if r_ is None or r_[0] != 1 or r_[2]['hp'] != hp0: ok = False; msgs.append(f'sealed Ring took gun damage {r_}')
    if not any(e[0] == 'fire' and e[3] == 'Ring' and e[4] == 0 for e in s2['elog']): ok = False; msgs.append('seal did not eat a shot')
    start_turn(s2, random.Random(5)); s2['hand'] = ['Strike']; s2['ram'] = 3
    if ('Strike', 70) not in actions(s2): ok = False; msgs.append('unsealed Ring not targetable on +1')
    else:
        wd = WARD if warded(s2, find_unit(s2, 70)[2]) else 0
        apply(s2, ('Strike', 70))
        if find_unit(s2, 70)[2]['hp'] != hp0 - (STRIKE_DMG - wd): ok = False; msgs.append('unsealed Ring Strike')
    # (2) armor: a gun shot (1) does nothing to an armored Payload; a Strike (2) takes 1; a Trigger hit of v takes v - 1
    st = new(3); start_turn(st, random.Random(3)); st['adj']['hp'] = 10 ** 6; st['adj']['mx'] = 10 ** 6; st['sched'] = [5] * 20; st['nstrike'] = 0
    st['wheel'] = guns(); st['rot'] = 0
    pay = mk_unit(80, 'Payload', 2, 0); st['rings'] = [dict(units=[], wave=-1), dict(units=[pay], wave=0), dict(units=[mk_unit(81, 'Packet', 2, 0)], wave=1)]
    if warded(st, pay): ok = False; msgs.append('test setup warded')
    h0 = pay['hp']
    s2 = clone(st); s2['hand'] = []; end_turn(s2, None)
    pf = [e for e in s2['elog'] if e[0] == 'fire' and e[6] == 80]
    if not pf or any(e[4] != 0 for e in pf) or find_unit(s2, 80)[2]['hp'] != h0: ok = False; msgs.append(f'armor vs gun shot {pf}')
    s2 = clone(st); s2['hand'] = ['Strike']; s2['ram'] = 3; apply(s2, ('Strike', 80))
    if find_unit(s2, 80)[2]['hp'] != h0 - (STRIKE_DMG - ARMOR): ok = False; msgs.append('armor vs Strike')
    s2 = clone(st); s2['hand'] = ['Trigger']; s2['ram'] = 3; v = unit_hit(find_unit(s2, 81)[2])
    pv = trigger_preview(s2, 81); apply(s2, ('Trigger', 81)); f = find_unit(s2, 80)
    a1 = min(h0, max(0, v - ARMOR)); a2 = min(h0 - a1, max(0, v - ARMOR))
    if (f[2]['hp'] if f else 0) != h0 - a1 - a2 or [e[5] for e in pv if e[0] == 'unit'] != [x for x in (a1, a2) if True][:len([e for e in pv if e[0] == 'unit'])]:
        ok = False; msgs.append(f'armor vs Trigger {pv}')
    # (3) shield order: shield pips empty before HP (a gun shot on a shielded Jammer takes a shield pip, HP untouched)
    st = new(4); start_turn(st, random.Random(4)); st['adj']['hp'] = 10 ** 6; st['adj']['mx'] = 10 ** 6; st['sched'] = [5] * 20; st['nstrike'] = 0
    jm = mk_unit(90, 'Jammer', 1, 0)
    st['rings'] = [dict(units=[], wave=-1), dict(units=[jm], wave=0), dict(units=[], wave=-1)]
    st['wheel'] = [dict(t=t, hp=SL[t]['hp'], mx=SL[t]['hp'], jam=0) for t in ['TURRET', 'SHIELD', 'SHIELD', 'SHIELD', 'SHIELD', 'SHIELD']]
    sh0, hp0 = jm['sh'], jm['hp']
    s2 = clone(st); s2['hand'] = []; end_turn(s2, None); j2 = find_unit(s2, 90)[2]
    if sh0 and (j2['sh'], j2['hp']) != (sh0 - 1, hp0): ok = False; msgs.append(f'shield order {(j2["sh"], j2["hp"])}')
    if absorb('shield', 1, 3) != (1, 2) or absorb('armor', 0, 1) != (0, 0) or absorb('armor', 0, 3) != (0, 2) or absorb('sealed', 0, 9) != (0, 0) \
            or absorb('plain', 0, 2) != (0, 2) or absorb('shield', 2, 1, 1) != (0, 0): ok = False; msgs.append('absorb table')
    # (4) preview == resolve with V3: every Twist (ring, +/-1) of seeds 1..40, turns 1-3: end-turn preview equals the resolve; the twisted ring turns step + x
    n_v3 = 0
    for seed in range(1, 41):
        st = new(seed); rng = random.Random(seed)
        for _ in range(3):
            start_turn(st, rng); st['hand'] = sorted(st['hand'] + ['Twist']); st['ram'] = 9
            for a in [a for a in actions(st) if a[0] == 'Twist']:
                s2 = clone(st); apply(s2, a); pv = preview(s2); pre = clone(s2)
                end_turn(s2, None)
                if (pv['dealt'], pv['taken'], pv['hp'], pv['log']) != (s2['dealt'], s2['taken'], s2['hp'], s2['elog']) or not log_accounts(pre, s2, s2['elog']):
                    ok = False; msgs.append(f'V3 preview seed {seed} {a}')
                d = a[1][0]
                for u in pre['rings'][d]['units']:
                    f = find_unit(s2, u['id'])
                    if f and f[1] != (u['s'] + step(pre, 0, d)) % SECT: ok = False; msgs.append('V3 arrival')
                    if f and f[1] != (u['s'] + pre['rsched'][pre['turn'] - 1] + a[1][1]) % SECT: ok = False; msgs.append('V3 twist amount')
                for dd in range(1, NRING):
                    if dd == d: continue
                    for u in pre['rings'][dd]['units']:
                        f = find_unit(s2, u['id'])
                        if f and f[1] != (u['s'] + pre['rsched'][pre['turn'] - 1]) % SECT: ok = False; msgs.append('V3 other ring turned')
                n_v3 += 1
            end_turn(st, None); st['hp'] = 999
            if status(st): break
    # (4b) chip slices: a hit of 3 on an intact 2-HP SHIELD -> cracked, SHIELD_BLOCK blocked, rest to HP; on a gun slice -> cracked, 1 blocked; a cracked slice then breaks
    if SLICE_RULE == 'chip':
        st = new(5); sl = dict(t='SHIELD', hp=2, mx=2, jam=0)
        if hit_slice(st, sl, 3) != (min(3, SHIELD_BLOCK), 3 - min(3, SHIELD_BLOCK)) or sl['hp'] != 1: ok = False; msgs.append('chip shield')
        if hit_slice(st, sl, 3) != (min(3, SHIELD_BLOCK), 3 - min(3, SHIELD_BLOCK)) or sl['hp'] != 0: ok = False; msgs.append('chip shield break')
        if hit_slice(st, sl, 3) != (0, 3): ok = False; msgs.append('broken slice blocks')
        sl = dict(t='BURST', hp=2, mx=2, jam=0)
        if hit_slice(st, sl, 3) != (1, 2) or sl['hp'] != 1 or not active(sl): ok = False; msgs.append('chip gun')
        hit_slice(st, sl, 1)
        if active(sl): ok = False; msgs.append('broken gun still active')
    # (5) pips: every count on a fresh board is small (HP <= 5 per sector of width, chevrons <= HIT_CAP, slices <= 4)
    for seed in range(1, 31):
        st = new(seed)
        for d, u in board_units(st):
            if u['hp'] > 5 * u['w'] or unit_hit(u) > HIT_CAP: ok = False; msgs.append('pip range unit')
        if max(sl['hp'] for sl in st['wheel']) > 4: ok = False; msgs.append('pip range slice')
    print(f'selftest E8: sealed Ring, armor vs gun / Strike / Trigger, shield order, chip slices, V3 Twist preview==resolve {n_v3} twists; problems: {msgs[:4] if msgs else "none"}')
    return ok


def selftest_e9():
    """E9: Brace blocks a whole landing (and only one); whole-landing SHIELD; soak preview == resolve on every END TURN option; the seal on a 12-HP Ring"""
    global SHIELD_WHOLE
    ok = True; msgs = []
    # (1) Brace, hand-built: a Jammer and the Adjuster strike land on the same braced slice; the first landing is blocked entirely (no chip, no jam), the second is not
    st = new(1); start_turn(st, random.Random(1)); st['adj']['hp'] = 10 ** 6; st['adj']['mx'] = 10 ** 6
    st['wheel'] = [dict(t='SHIELD', hp=2, mx=2, jam=0) for _ in range(SECT)]; st['rot'] = 0
    st['rings'] = [dict(units=[mk_unit(40, 'Jammer', 1, 2)], wave=0), dict(units=[], wave=-1), dict(units=[], wave=-1)]
    st['hand'] = ['Brace']; st['ram'] = 3
    if len([a for a in actions(st) if a[0] == 'Brace']) != SECT: ok = False; msgs.append('Brace targets')
    apply(st, ('Brace', slice_at(st, 2)))
    s2 = clone(st); end_turn(s2, None); h = [e for e in s2['elog'] if e[0] == 'hit']
    if len(h) != 1 or h[0][16] != 1 or h[0][7] != 0 or s2['wheel'][slice_at(st, 2)] != dict(t='SHIELD', hp=2, mx=2, jam=0) or s2['hp'] != st['hp']:
        ok = False; msgs.append(f'Brace block {h}')
    st['adj']['hp'] = 50; st['adj']['mx'] = 50; st['sched'] = [2] * 20; st['nstrike'] = 0; st['turn'] = 3
    while adj_phase(st['turn']) != 2: st['turn'] += 1
    s2 = clone(st); end_turn(s2, None); h = [e for e in s2['elog'] if e[0] == 'hit']
    if [e[16] for e in h] != [1, 0] or h[1][7] + h[1][6] != h[1][4]: ok = False; msgs.append(f'Brace blocks only one landing {h}')
    # (1b) every Brace of seeds 1..40, turns 1-3: preview == resolve, the log accounts for every change
    n_br = 0
    for seed in range(1, 41):
        st = new(seed); rng = random.Random(seed)
        for _ in range(3):
            start_turn(st, rng); st['hand'] = sorted(st['hand'] + ['Brace']); st['ram'] = 9
            for a in [a for a in actions(st) if a[0] == 'Brace']:
                s2 = clone(st); apply(s2, a); pv = preview(s2); pre = clone(s2); end_turn(s2, None)
                if (pv['taken'], pv['hp'], pv['wheel'], pv['log']) != (s2['taken'], s2['hp'], tuple((w['hp'], w['jam']) for w in s2['wheel']), s2['elog']) \
                        or not log_accounts(pre, s2, s2['elog']): ok = False; msgs.append(f'Brace preview seed {seed}')
                s3 = clone(st); end_turn(s3, None)
                if s2['taken'] > s3['taken']: ok = False; msgs.append('Brace raised damage')
                n_br += 1
            end_turn(st, None); st['hp'] = 999
            if status(st): break
    # (2) whole-landing SHIELD (E_SHWHOLE): an intact SHIELD blocks all of its first landing this turn (and is chipped); its second landing that turn: SHIELD_BLOCK
    sw0 = SHIELD_WHOLE; SHIELD_WHOLE = True
    st = new(2); start_turn(st, random.Random(2)); st['wheel'] = [dict(t='SHIELD', hp=2, mx=2, jam=0) for _ in range(SECT)]; st['rot'] = 0
    u = mk_unit(41, 'Packet', 1, 0); u['g'] = 2
    e1 = land_on_slice(st, u, 0, 4); e2 = land_on_slice(st, u, 0, 4)
    if (e1[6], e1[7], e1[11]) != (4, 0, 1) or (e2[6], e2[7], e2[11]) != (min(4, SHIELD_BLOCK), 4 - min(4, SHIELD_BLOCK), 0): ok = False; msgs.append(f'whole shield {e1} {e2}')
    start_turn(st, random.Random(3)); st['wheel'][0]['hp'] = 2
    e3 = land_on_slice(st, u, 0, 4)
    if e3[7] != 0: ok = False; msgs.append('whole shield not reset next turn')
    n_sw = 0
    for seed in range(1, 21):
        st = new(seed); rng = random.Random(seed)
        for _ in range(4):
            start_turn(st, rng); pv = preview(st); pre = clone(st); end_turn(st, None)
            if (pv['taken'], pv['log']) != (st['taken'], st['elog']) or not log_accounts(pre, st, st['elog']): ok = False; msgs.append('whole shield preview')
            n_sw += 1; st['hp'] = 999
            if status(st): break
    SHIELD_WHOLE = sw0
    # (3) soak: every END TURN option of seeds 1..60 (random plays first): preview == resolve, the log accounts, only chosen slices soak,
    #     and soaking never costs more HP than not soaking
    n_opt = 0; n_soaked = 0; rr = random.Random(7)
    for seed in range(1, 61):
        st = new(seed); rng = random.Random(seed)
        for _ in range(TURN_CAP):
            start_turn(st, rng)
            for _ in range(rr.randrange(0, 3)):
                acts = actions(st)
                if not acts: break
                apply(st, rr.choice(acts))
            opts = end_options(st)
            if opts[0] is not None: ok = False; msgs.append('no-soak option missing')
            if len(set(opts)) != len(opts): ok = False; msgs.append('duplicate soak option')
            base = clone(st); end_turn(base, None)
            for o in opts:
                s2 = clone(st); pv = preview(s2, o); pre = clone(s2); end_turn(s2, o)
                if (pv['dealt'], pv['taken'], pv['hp'], pv['wheel'], pv['log']) != (s2['dealt'], s2['taken'], s2['hp'], tuple((w['hp'], w['jam']) for w in s2['wheel']), s2['elog']) \
                        or not log_accounts(pre, s2, s2['elog']): ok = False; msgs.append(f'soak preview seed {seed} {o}')
                sk = [slice_at(pre, e[3]) for e in s2['elog'] if e[0] == 'hit' and e[15] > 0]; o = split_opt(o)[0]          # E12: a set option carries its soak option
                if o is None and sk: ok = False; msgs.append('soaked without a choice')
                if o not in (None, 'all') and any(i not in o for i in sk): ok = False; msgs.append('unchosen slice soaked')
                if s2['taken'] + sum(e[15] for e in s2['elog'] if e[0] == 'hit') < base['taken']: ok = False; msgs.append('soak lost pips')
                n_opt += 1; n_soaked += bool(sk)
            end_turn(st, opts[-1]); st['hp'] = 999
            if status(st): break
    # (4) the seal: a 12-HP Ring sealed on ring +2 eats every gun shot there; played with no cards, guns alone never clear it before it lands
    n_ring = 0; n_eaten = 0
    for seed in range(1, 200):
        st = new(seed, None, 'E')      # E11: the Ring climax is an Elite / Rack climax
        if not any(k == 'Ring' for k, w, s_ in st['lineup'][-1]): continue
        rng = random.Random(seed); st['adj']['hp'] = 10 ** 6; st['adj']['mx'] = 10 ** 6; landed = False
        for _ in range(TURN_CAP):
            start_turn(st, rng); st['hand'] = []; st['hp'] = 10 ** 6
            rid = [u['id'] for d, u in board_units(st) if u['kind'] == 'Ring']
            sealed_now = any(d == 2 and u['kind'] == 'Ring' for d, u in board_units(st))
            end_turn(st, None)
            if sealed_now:
                n_eaten += sum(1 for e in st['elog'] if e[0] == 'fire' and e[3] == 'Ring')
                if any(e[0] == 'fire' and e[3] == 'Ring' and e[4] != 0 for e in st['elog']): ok = False; msgs.append('sealed Ring took a gun shot')
            if rid and any(e[0] == 'hit' and e[14] == rid[0] for e in st['elog']): landed = True
            if status(st): break
        if not landed: ok = False; msgs.append(f'idle guns cleared the Ring seed {seed}')
        n_ring += 1
        if n_ring >= 12: break
    if unit_hp('Ring', 6) != UNIT['Ring']['hp'] * 6: ok = False; msgs.append('Ring HP')
    print(f'selftest E9: Brace hand-built + {n_br} Braces preview==resolve; whole-landing SHIELD {n_sw} turns; soak {n_opt} END TURN options preview==resolve ({n_soaked} soaked); '
          f'seal: {n_ring} Ring climaxes land under idle guns ({n_eaten} shots eaten by the seal); problems: {msgs[:4] if msgs else "none"}')
    return ok


def selftest_e10():
    """E10: Trigger-kill refund preview == resolve (both modes, the cap); HP-first ordering; the early-turn change (RAM, hand, dense opening waves)"""
    global REFUND, REFCAP, RAM_EARLY, HAND_EARLY, EARLY_WAVES, EARLY_GROW
    ok = True; msgs = []; saved = (REFUND, REFCAP, RAM_EARLY, HAND_EARLY, EARLY_WAVES); g0 = EARLY_GROW
    n_ref = {}; n_trig = 0
    n_lines = 0; n_zero = 0; pip_bad = 0; n_turns = 0; dense = dense2 = 0
    try:
        # (1) hand-built: a grown 1-wide Packet on ring +2 (hit 3) kills a 3-HP Packet on ring +1: one refund, previewed and resolved
        for mode in ('ram', 'draw'):
            REFUND = mode; REFCAP = 1
            st = new(1); start_turn(st, random.Random(1))
            a = mk_unit(50, 'Packet', 1, 3); b = mk_unit(51, 'Packet', 1, 3); b['g'] = 1
            st['rings'] = [dict(units=[], wave=-1), dict(units=[a], wave=0), dict(units=[b], wave=1)]
            st['hand'] = ['Trigger']; st['ram'] = 2; h0 = list(st['hand'])
            pv = trigger_preview(st, 51)
            if unit_hit(b) < a['hp'] or [e[0] for e in pv] != ['unit', 'refund']: ok = False; msgs.append(f'hand-built refund preview {mode} {pv}')
            apply(st, ('Trigger', 51))
            if tlog_as_preview(st['tlog']) != pv: ok = False; msgs.append(f'hand-built refund resolve {mode}')
            if mode == 'ram' and st['ram'] != 2 - COST['Trigger'] + 1: ok = False; msgs.append('refund RAM')
            if mode == 'draw' and (st['ram'] != 2 - COST['Trigger'] or len(st['hand']) != len(h0) or st['hand'] != [pv[1][2]]): ok = False; msgs.append(f'refund draw {st["hand"]} {pv}')
        # (2) every Trigger (then a second Trigger after it: the cap) of seeds 1..60, turns 1-4, caps 1 and 2, both modes: preview == resolve,
        #     RAM / hand deltas equal the previewed refunds, refunds this turn never exceed the cap, and the end-turn preview still equals the resolve
        for mode in ('ram', 'draw'):
            for cap in (1, 2):
                REFUND = mode; REFCAP = cap; n_ref[(mode, cap)] = 0
                for seed in range(1, 61):
                    st = new(seed); rng = random.Random(seed)
                    for _ in range(4):
                        start_turn(st, rng); st['hand'] = sorted(st['hand'] + ['Trigger', 'Trigger']); st['ram'] = 9
                        for a in [a for a in actions(st) if a[0] == 'Trigger']:
                            s2 = clone(st)
                            for step_ in range(2):
                                tr = [x for x in actions(s2) if x[0] == 'Trigger']
                                if not tr: break
                                a2 = a if step_ == 0 else tr[0]
                                pv = trigger_preview(s2, a2[1]); ram0 = s2['ram']; hand0 = list(s2['hand']); n0 = len(s2['tlog'])
                                apply(s2, a2); got = tlog_as_preview(s2['tlog'][n0:])
                                if got != pv: ok = False; msgs.append(f'refund preview {mode} {cap} seed {seed}')
                                nr = sum(1 for e in pv if e[0] == 'refund'); n_ref[(mode, cap)] += nr; n_trig += 1
                                if mode == 'ram' and s2['ram'] != ram0 - COST['Trigger'] + nr: ok = False; msgs.append('refund RAM delta')
                                if mode == 'draw':
                                    h = list(hand0); h.remove('Trigger'); h = sorted(h + [e[2] for e in pv if e[0] == 'refund' and e[2]])
                                    if s2['hand'] != h: ok = False; msgs.append('refund hand delta')
                                if s2['refn'] > cap: ok = False; msgs.append('refund cap')
                            p2 = preview(s2); pre = clone(s2); end_turn(s2, None)
                            if (p2['taken'], p2['hp'], p2['log']) != (s2['taken'], s2['hp'], s2['elog']) or not log_accounts(pre, s2, s2['elog']): ok = False; msgs.append('end preview after refund')
                        end_turn(st, None); st['hp'] = 999
                        if status(st): break
        REFUND, REFCAP = saved[0], saved[1]
        # (3) HP-first ordering: in every enumerated turn of seeds 1..12 (greedy play), lines are ranked by HP lost first: no 0-HP line below a line that
        #     takes HP, HP lost never decreases down the list, and slice pips lost never decrease within one HP value
        if SCORE_MODE == 'hp':
            for seed in range(1, 13):
                st = new(seed); rng = random.Random(seed)
                for _ in range(TURN_CAP):
                    start_turn(st, rng)
                    outs, _ = census.enumerate_outcomes(g, clone(st))
                    tk = [o['taken'] for o in outs]
                    if tk != sorted(tk): ok = False; msgs.append(f'HP-first order seed {seed} turn {st["turn"]}')
                    for i in range(1, len(outs)):
                        if outs[i]['taken'] == outs[i - 1]['taken'] and outs[i]['slost'] < outs[i - 1]['slost']: pip_bad += 1
                    n_lines += len(outs); n_zero += sum(1 for x in tk if x == 0); n_turns += 1
                    st = pickle.loads(outs[0]['blob'])
                    if status(st): break
            if pip_bad: ok = False; msgs.append(f'pip order {pip_bad}')
        # (4) early turns: RAM_EARLY / HAND_EARLY set turns 1-2 (then the wheel's RAM and HAND); EARLY_WAVES packs waves 1-2 (count and width cap)
        RAM_EARLY = [3, 3]; HAND_EARLY = [4, 4]; EARLY_WAVES = [3, 5]; EARLY_GROW = 1
        for seed in range(1, 21):
            st = new(seed); rng = random.Random(seed)
            if any(u['g'] != (1 if u['kind'] != 'Ring' else 0) for r in st['rings'][1:1 + EARLY_N] for u in r['units']) or any(u['g'] for r in st['rings'][1 + EARLY_N:] for u in r['units']): ok = False; msgs.append('early growth')
            for t in range(1, 5):
                start_turn(st, rng)
                if st['ram'] != (3 if t <= 2 else WHEELS[WHEEL]['ram']) or len(st['hand']) != (4 if t <= 2 else HAND): ok = False; msgs.append(f'early turn {t} ram {st["ram"]} hand {st["hand"]}')
                end_turn(st, None); st['hp'] = 999
            for i in (0, 1):
                w = st['lineup'][i]
                if len(w) > 3 or sum(x[1] for x in w) > 5: ok = False; msgs.append('early wave size')
        dense2 = sum(len(new(sd)['lineup'][0]) for sd in range(1, 41))
        EARLY_WAVES = []; dense = sum(len(new(sd)['lineup'][0]) for sd in range(1, 41))
        if dense2 <= dense: ok = False; msgs.append('dense waves not denser')
        RAM_EARLY, HAND_EARLY, EARLY_WAVES = saved[2], saved[3], saved[4]; EARLY_GROW = g0
        # wave 3 onward never carries the early growth
        st = new(7); st['nfut'] = 2; w3 = enter_wave(st, 2)
        if any(u['g'] for u in w3['units']): ok = False; msgs.append('early growth leaked to wave 3')
        # the shipped defaults hold on turns 1..3
        st = new(5); rng = random.Random(5)
        for t in range(1, 4):
            start_turn(st, rng)
            if st['ram'] != turn_ram(t) or len(st['hand']) != (HAND_EARLY[t - 1] if t <= len(HAND_EARLY) else HAND): ok = False; msgs.append('default early turns')
            end_turn(st, None); st['hp'] = 999
    finally:
        REFUND, REFCAP, RAM_EARLY, HAND_EARLY, EARLY_WAVES = saved; EARLY_GROW = g0
    print(f'selftest E10: refund {n_trig} Triggers preview==resolve (refunds ram/1 {n_ref.get(("ram", 1))}, ram/2 {n_ref.get(("ram", 2))}, draw/1 {n_ref.get(("draw", 1))}, draw/2 {n_ref.get(("draw", 2))}); '
          f'HP-first order {n_turns} turns, {n_lines} lines ({n_zero} at 0 HP), pip-order breaks {pip_bad}; defaults RAM_EARLY {RAM_EARLY} HAND_EARLY {HAND_EARLY} EARLY_WAVES {EARLY_WAVES} EARLY_GROW {EARLY_GROW}; '
          f'opening wave units over 40 seeds {dense} plain -> {dense2} dense; problems: {msgs[:4] if msgs else "none"}')
    return ok


# ---------------- E11: the netrun layer (HP carries over) ----------------
def run_nodes(shape=None, heal=None):
    """the netrun's node list: RUN_SHAPE, with a REST node before the last fight when the heal mode has 'rest' (and the shape has none)"""
    nodes = list(RUN_SHAPE if shape is None else shape); heal = HEAL if heal is None else heal
    if 'rest' in heal and 'REST' not in nodes: nodes.insert(len(nodes) - 1, 'REST')
    return nodes


def heal_amount(hp, kind, heal=None):
    """pure: pips healed at a heal source ('rest' = a REST node, 'post' = after a won fight), never above RUN HP"""
    heal = HEAL if heal is None else heal
    if kind == 'rest' and 'rest' in heal: n = REST_PCT * MAXHP // 100
    elif kind == 'post' and 'post' in heal: n = POST_HEAL
    else: n = 0
    return max(0, min(n, MAXHP - hp))


def play_netrun(run_seed, play_fn, shape=None, heal=None):
    """one netrun: play_fn(fight_seed, hp_in, node) -> fight result dict with 'hp' and 'win'. HP carries from fight to fight;
    heals per heal_amount; a loss ends the run. Returns dict(fights=[...], survived, hp_end, healed, nodes, log)."""
    hp = MAXHP; fights = []; healed = 0; nodes = run_nodes(shape, heal); log = []
    for i, node in enumerate(nodes):
        if node == 'REST':
            h = heal_amount(hp, 'rest', heal); hp += h; healed += h; log.append(('rest', h, hp)); continue
        f = play_fn(run_seed * 100 + i, hp, node)
        f['hp_in'] = hp; f['node'] = node; f['idx'] = i; fights.append(f)
        hp = f['hp']
        if not f['win'] or hp <= 0:
            return dict(fights=fights, survived=False, hp_end=hp, healed=healed, nodes=nodes, log=log)
        h = heal_amount(hp, 'post', heal); hp += h; healed += h; f['post_heal'] = h; log.append(('post', h, hp))
    return dict(fights=fights, survived=True, hp_end=hp, healed=healed, nodes=nodes, log=log)


def idle_fight(seed, hp, node):
    """a fight played with no cards and no soak (the selftest's cheap policy)"""
    st = new(seed, hp, node); rng = random.Random(seed)
    while True:
        start_turn(st, rng); st['hand'] = []; end_turn(st, None)
        if status(st) or st['turn'] > TURN_CAP: break
    return dict(hp=st['hp'], win=status(st) == 'win', hp0=st['hp0'], taken_sum=st['hp0'] - st['hp'])


def selftest_e11():
    """E11: no Trace anywhere; run HP carries over exactly; heal accounting; elite / Rack lineups; preview == resolve on elite and Rack fights"""
    global HEAL
    ok = True; msgs = []
    # (1) no Trace: no Trace state, no Trace table, no lockdown entry; playing a card changes RAM by exactly its cost (plus a RAM refund)
    st = new(1)
    for k in ('trace', 'maxtrace', 'locks', 'tgain'):
        if k in st: ok = False; msgs.append(f'state has {k}')
    for k in ('LOUD', 'TRACE_CAP', 'LOCK_HIT', 'TRACE_DECAY', 'STAR_HEAT'):
        if k in globals(): ok = False; msgs.append(f'global {k}')
    if 'heat' in CHALLENGES or 'heat' in CHALLENGE_ORDER: ok = False; msgs.append('heat challenge')
    n_cards = 0; rr = random.Random(5)
    for seed in range(1, 41):
        st = new(seed); rng = random.Random(seed)
        for _ in range(TURN_CAP):
            start_turn(st, rng); st['ram'] = 9
            for _ in range(rr.randrange(0, 5)):
                acts = actions(st)
                if not acts: break
                a = rr.choice(acts); r0 = st['ram']; nref = st['refn']; apply(st, a)
                if st['ram'] != r0 - COST[a[0]] + (st['refn'] - nref if REFUND == 'ram' else 0): ok = False; msgs.append(f'card economy {a}')
                n_cards += 1
            end_turn(st, None)
            if any(e[0] == 'lock' for e in st['elog']): ok = False; msgs.append('lockdown entry')
            st['hp'] = 999
            if status(st): break
    # (2) carry-over and heal accounting over 30 idle netruns per heal mode (HP lowered so the idle runs reach the heals)
    n_runs = 0; n_f = 0; saved = HEAL
    def stub_fight(seed, hp, node):          # a real fight start (new() takes the run HP), then a seeded loss of 0..4 pips (a loss when it reaches 0)
        st = new(seed, hp, node)
        if st['hp'] != hp or st['hp0'] != hp: msgs.append('new() ignores run HP')
        out = hp - random.Random(seed).randrange(0, 5)
        return dict(hp=out, win=out > 0, hp0=hp, taken_sum=hp - out)
    try:
        for hm in ('none', 'rest', 'post', 'rest+post'):
            HEAL = hm
            for rs in range(1, 31):
                res = play_netrun(rs, idle_fight if rs <= 5 else stub_fight); hp = MAXHP; healed = 0; fi = 0; li = 0
                for node in res['nodes']:
                    if node == 'REST':
                        if fi < len(res['fights']) and not res['fights'][fi - 1]['win']: break
                        if li >= len(res['log']): break
                        e = res['log'][li]; li += 1
                        if e[0] != 'rest' or e[1] != min(REST_PCT * MAXHP // 100, MAXHP - hp) or 'rest' not in hm: ok = False; msgs.append(f'rest heal {e}')
                        hp += e[1]; healed += e[1]; continue
                    if fi >= len(res['fights']): break
                    f = res['fights'][fi]; fi += 1; n_f += 1
                    if f['hp_in'] != hp or f['hp0'] != hp: ok = False; msgs.append(f'carry-over run {rs} fight {fi}: {f["hp_in"]} vs {hp}')
                    hp = f['hp']
                    if f['taken_sum'] != f['hp_in'] - f['hp']: ok = False; msgs.append('fight HP accounting')
                    if not f['win'] or hp <= 0: break
                    e = res['log'][li]; li += 1
                    want = min(POST_HEAL, MAXHP - hp) if 'post' in hm else 0
                    if e[0] != 'post' or e[1] != want: ok = False; msgs.append(f'post heal {e} want {want}')
                    hp += e[1]; healed += e[1]
                    if hp > MAXHP: ok = False; msgs.append('heal above RUN HP')
                if healed != res['healed'] or hp != res['hp_end']: ok = False; msgs.append(f'heal sum run {rs} {hm}: {healed} {res["healed"]} {hp} {res["hp_end"]}')
                if res['survived'] != all(f['win'] and f['hp'] > 0 for f in res['fights']) or (res['survived'] and len(res['fights']) != sum(1 for x in res['nodes'] if x != 'REST')):
                    ok = False; msgs.append('survival accounting')
                n_runs += 1
    finally:
        HEAL = saved
    # (3) elite / Rack: lineup length, Adjuster HP and entry growth from node_cfg; the climax stays the last wave
    for node in ('N', 'E', 'R'):
        xw, gr, ahp = node_cfg(node)[:3]
        for seed in range(1, 21):
            st = new(seed, None, node)
            if len(st['lineup']) != NWAVES + xw or st['adj']['hp'] != ahp: ok = False; msgs.append(f'{node} lineup')
            last = [k for k, w, s_ in st['lineup'][-1]]
            if 'Payload' not in last and 'Ring' not in last: ok = False; msgs.append(f'{node} climax')
            for d, r in enumerate(st['rings']):
                for u in r['units']:
                    want = 0 if u['kind'] == 'Ring' else min(HIT_CAP, (EARLY_GROW if r['wave'] < EARLY_N else 0) + gr)
                    if u['g'] != want: ok = False; msgs.append(f'{node} growth {u["g"]} want {want}')
    # (4) preview == resolve on elite and Rack fights (random legal plays, every END TURN option)
    n_pv = 0
    for node in ('E', 'R'):
        for seed in range(1, 31):
            st = new(seed, None, node); rng = random.Random(seed)
            for _ in range(TURN_CAP):
                start_turn(st, rng)
                for _ in range(rr.randrange(0, 4)):
                    acts = actions(st)
                    if not acts: break
                    apply(st, rr.choice(acts))
                for o in end_options(st):
                    s2 = clone(st); pv = preview(s2, o); pre = clone(s2); end_turn(s2, o)
                    if (pv['dealt'], pv['taken'], pv['hp'], pv['log']) != (s2['dealt'], s2['taken'], s2['hp'], s2['elog']) or not log_accounts(pre, s2, s2['elog']):
                        ok = False; msgs.append(f'preview {node} seed {seed}')
                    n_pv += 1
                end_turn(st, None); st['hp'] = 999
                if status(st): break
    if any(m == 'new() ignores run HP' for m in msgs): ok = False
    print(f'selftest E11: no Trace ({n_cards} cards cost RAM only); netrun carry-over {n_runs} runs / {n_f} fights over 4 heal modes; elite / Rack lineups; '
          f'preview==resolve {n_pv} elite / Rack END TURN options; problems: {msgs[:4] if msgs else "none"}')
    return ok


# ---------------- E12 selftest ----------------
def _skey(st):
    """state identity for the E12 checks (key() plus the whole printed schedule)"""
    return (key(st), tuple(st['rsched']), st.get('twp', 0))


def selftest_e12():
    """E12: the 'set' rule (preview == resolve on every set option; a set never changes this END TURN; next turn's step is the set value;
    a ring +2 wave lands at sector + this step + the set step; the planner fast path equals end_turn; plain options equal E11),
    plus the measured knobs 'retain' (card conservation, hand refill), 'twd' (delayed Twist lands where arrival_sector says) and 'tag' (a hit unit never grows again)"""
    global E12
    ok = True; msgs = []; saved = set(E12); rr = random.Random(12)
    n_set = n_land = n_fast = n_e11 = n_pv = 0
    try:
        E12 = {'set'}
        for seed in range(1, 61):
            st = new(seed); rng = random.Random(seed)
            for _ in range(TURN_CAP):
                start_turn(st, rng)
                for _ in range(rr.randrange(0, 4)):
                    acts = actions(st)
                    if not acts: break
                    apply(st, rr.choice(acts))
                opts = end_options(st); xs = set_choices(st)
                base = [o for o in opts if split_opt(o)[1] is None]
                if len(opts) != len(base) * (1 + len(xs)): ok = False; msgs.append('option count')
                if any(x not in SET_STEPS or x == printed_next(st) for x in xs): ok = False; msgs.append('set values')
                after = {}
                for o in opts:
                    s2 = clone(st); pv = preview(s2, o); pre = clone(s2); end_turn(s2, o); n_pv += 1
                    if (pv['dealt'], pv['taken'], pv['hp'], pv['log']) != (s2['dealt'], s2['taken'], s2['hp'], s2['elog']) or not log_accounts(pre, s2, s2['elog']):
                        ok = False; msgs.append(f'preview set seed {seed}')
                    if _skey(pv['after']) != _skey(s2): ok = False; msgs.append('preview state')
                    after[repr(o)] = s2
                for o in base:
                    p = after[repr(o)]
                    # E11 equality: the plain option resolves exactly as with the rule off
                    E12 = set(); s0 = clone(st); end_turn(s0, o); E12 = {'set'}; n_e11 += 1
                    if _skey(s0) != _skey(p): ok = False; msgs.append('plain option differs from E11')
                    # the planner fast path
                    xa = set_choices_after(p)
                    if status(p) is None and sorted(xa) != sorted(xs): ok = False; msgs.append(f'fast choices {xa} vs {xs}')
                    for x, sv in set_variants(p, xa):
                        n_fast += 1
                        if _skey(sv) != _skey(after[repr(('set', o, x))]): ok = False; msgs.append('fast path state')
                    for x in xs:
                        q = after[repr(('set', o, x))]; n_set += 1
                        # a set never changes this END TURN
                        if (q['elog'], q['taken'], q['dealt'], q['hp'], q['wheel'], q['rings'], q['rot']) != (p['elog'], p['taken'], p['dealt'], p['hp'], p['wheel'], p['rings'], p['rot']):
                            ok = False; msgs.append('set changed this END TURN')
                        if status(q): continue
                        # next turn's step is the set value; the turn after is the printed one
                        q2 = clone(q); q2['hold'] = 0
                        if step(q2, 0) != x or schedule(q2)[0] != x or step(q2, 1) != p['rsched'][p['turn']]: ok = False; msgs.append('set step not next')
                        # a wave on ring +1 now (ring +2 before this END TURN) lands, with no more cards, at its sector + the set step
                        lands = {}
                        for k, lg, bef, aft in outlook(q, 2):
                            for e in lg:
                                if k == 1 and e[0] == 'hit' and e[2] != 'Adjuster': lands.setdefault(e[14], set()).add(e[1])
                        for u in q['rings'][1]['units']:
                            want = set(covers(dict(u, s=(u['s'] + x) % SECT)))
                            if u['id'] in lands:
                                n_land += 1
                                if not lands[u['id']] <= want: ok = False; msgs.append(f'landing {lands[u["id"]]} vs {want}')
                end_turn(st, rr.choice(opts)); st['hp'] = 999
                if status(st): break
        # retain: cards are conserved; unplayed cards stay; the hand refills to HAND
        E12 = {'retain'}; n_ret = 0
        for seed in range(1, 31):
            st = new(seed); rng = random.Random(seed)
            for _ in range(TURN_CAP):
                kept = list(st['hand']); start_turn(st, rng)
                if sorted(st['hand'] + st['pile'] + st['discard']) != sorted(DECK): ok = False; msgs.append('retain conservation')
                if any(st['hand'].count(c) < kept.count(c) for c in set(kept)): ok = False; msgs.append('retain lost a card')
                if len(st['hand']) != HAND and len(st['pile']) + len(st['discard']) > 0: ok = False; msgs.append('retain refill')
                st['ram'] = 9
                for _ in range(rr.randrange(0, 3)):
                    acts = actions(st)
                    if not acts: break
                    apply(st, rr.choice(acts))
                h = list(st['hand']); end_turn(st, None); n_ret += 1
                if st['hand'] != h[:RETAIN]: ok = False; msgs.append('retain end')
                st['hp'] = 999
                if status(st): break
        # twd: a Twist on ring +2 does not turn it this END TURN; next END TURN the same wave turns printed + x; arrival_sector predicts it
        n_twd = 0; n_tw1 = 0
        for mode in ('twd', 'twl'):
          E12 = {mode}
          for seed in range(1, 41):
              st = new(seed); rng = random.Random(seed)
              for _ in range(4):
                  start_turn(st, rng)
                  if st['rings'][2]['units'] and not status(st):
                      st['hand'] = sorted(st['hand'] + ['Twist']); st['ram'] = 9
                      tw = [a for a in actions(st) if a[0] == 'Twist']
                      if mode == 'twd' and any(a[1][0] != 2 for a in tw): ok = False; msgs.append('twd target ring')
                      for a in [t for t in tw if t[1][0] == 1]:          # twl: a Twist on ring +1 turns it at this END TURN (its last step), as in E11
                          s2 = clone(st); s2['hand'] = ['Twist']; apply(s2, a); x = a[1][1]
                          st0 = step(s2, 0); old = {u['id']: u['s'] for u in s2['rings'][1]['units']}; end_turn(s2, None); n_tw1 += 1
                          for u in s2['rings'][0]['units']:
                              if u['id'] in old and u['s'] != (old[u['id']] + st0 + x) % SECT: ok = False; msgs.append('twl ring +1 not now')
                          if s2['twp'] != 0: ok = False; msgs.append('twl ring +1 pending')
                      for a in [t for t in tw if t[1][0] == 2]:
                          s2 = clone(st); s2['hand'] = ['Twist']; apply(s2, a); x = a[1][1]
                          u0 = {u['id']: arrival_sector(s2, 2, u['s']) for u in s2['rings'][2]['units']}
                          st0 = step(s2, 0); old = {u['id']: u['s'] for u in s2['rings'][2]['units']}; end_turn(s2, None)
                          for u in s2['rings'][1]['units']:
                              if u['id'] in old and u['s'] != (old[u['id']] + st0) % SECT: ok = False; msgs.append('twd turned this END TURN')
                          if s2['twp'] != x: ok = False; msgs.append('twd pending')
                          if status(s2): continue
                          start_turn(s2, random.Random(1)); s2['hand'] = []
                          end_turn(s2, None); n_twd += 1
                          for u in s2['rings'][0]['units']:
                              if u['id'] in u0 and u['s'] != u0[u['id']]: ok = False; msgs.append(f'twd arrival {u["s"]} vs {u0[u["id"]]}')
                  st['hand'] = []; end_turn(st, None); st['hp'] = 999
                  if status(st): break
        # trig2: Trigger targets ring +2 only; the combined final candidates keep preview == resolve on every END TURN option
        n_t2 = 0; n_cmb = 0
        for combo in ({'trig2', 'set'}, {'twl', 'set'}):
            E12 = set(combo)
            for seed in range(1, 31):
                st = new(seed); rng = random.Random(seed)
                for _ in range(TURN_CAP):
                    start_turn(st, rng); st['hand'] = sorted(st['hand'] + ['Trigger', 'Twist']); st['ram'] = 9
                    for a in actions(st):
                        if a[0] == 'Trigger':
                            d_ = find_unit(st, a[1])[0]; n_t2 += 'trig2' in combo
                            if 'trig2' in combo and d_ != 2: ok = False; msgs.append('trig2 target ring')
                    for _ in range(rr.randrange(0, 4)):
                        acts = actions(st)
                        if not acts: break
                        apply(st, rr.choice(acts))
                    for o in end_options(st):
                        s2 = clone(st); pv = preview(s2, o); pre = clone(s2); end_turn(s2, o); n_cmb += 1
                        if (pv['dealt'], pv['taken'], pv['hp'], pv['log']) != (s2['dealt'], s2['taken'], s2['hp'], s2['elog']) or not log_accounts(pre, s2, s2['elog']) or _skey(pv['after']) != _skey(s2):
                            ok = False; msgs.append(f'preview {sorted(combo)} seed {seed}')
                    end_turn(st, rr.choice(end_options(st))); st['hp'] = 999
                    if status(st): break
        # tag: once hit, a unit's growth never rises again
        E12 = {'tag'}; n_tag = 0
        for seed in range(1, 31):
            st = new(seed); rng = random.Random(seed); g = {}
            for _ in range(TURN_CAP):
                start_turn(st, rng); st['ram'] = 9
                for _ in range(rr.randrange(0, 4)):
                    acts = actions(st)
                    if not acts: break
                    apply(st, rr.choice(acts))
                end_turn(st, None); st['hp'] = 999
                for d, u in board_units(st):
                    if u.get('tag'):
                        n_tag += 1
                        if u['id'] in g and u['g'] > g[u['id']][0] and g[u['id']][1]: ok = False; msgs.append('tag grew')
                    g[u['id']] = (u['g'], u.get('tag', 0))
                if status(st): break
    finally:
        E12 = saved
    print(f'selftest E12: set {n_pv} END TURN options preview==resolve, {n_set} set options leave this END TURN unchanged and set next step, '
          f'{n_land} ring +2 units land at sector + step + set step, {n_fast} fast-path states == end_turn, {n_e11} plain options == E11; '
          f'retain {n_ret} turns; twd / twl {n_twd} delayed ring +2 Twists land where arrival_sector said, {n_tw1} ring +1 Twists turn now; '
          f'trig2 {n_t2} Trigger targets on ring +2 only; {n_cmb} END TURN options preview==resolve under trig2+set and twl+set; tag {n_tag} tagged units; problems: {msgs[:4] if msgs else "none"}')
    return ok


if __name__ == '__main__':
    if '--selftest' in sys.argv: print('PASS' if all([selftest(), selftest_e7(), selftest_e8(), selftest_e9(), selftest_e10(), selftest_e11(), selftest_e12()]) else 'FAIL')
    if '--quick' in sys.argv:
        i = sys.argv.index('--quick'); quick(int(sys.argv[i + 1]) if len(sys.argv) > i + 1 and sys.argv[i + 1].isdigit() else 40)
