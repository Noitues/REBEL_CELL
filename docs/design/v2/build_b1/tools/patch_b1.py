"""B1 patch: build hooks (Firmware chip, Daemon, Bug card) on D4_N1's sim.py. Every hook is off by default (E11 + N1 unchanged)."""
P = 'D:/rc_tmp/combat_concepts/D4_B1/sim.py'
s = open(P).read()
def rep(a, b, n=1):
    global s
    assert s.count(a) == n, (a, s.count(a)); s = s.replace(a, b)
rep("\nWHEEL = E('E_WHEEL', 'Breaker')\n", """\nWHEEL = E('E_WHEEL', 'Breaker')
# ---- B1 build hooks (critic change 4; all off by default) ----
# Firmware: one socket per tower slice. E_FW = 'chip:slice index,...' (slice index 0-5 on the class tower). Chips: 'shot' = +1 gun shot (a gun slice),
# 'block' = +1 block on every landing it takes (any slice). Placeholder: 'shot' (the GDD's first set is RAILGUN = BURST + 1 shot).
FW_CHIPS = [(c.split(':')[0], int(c.split(':')[1])) for c in E('E_FW', '').split(',') if c]
FW_SHOT = int(E('E_FWSHOT', 1)); FW_BLOCK = int(E('E_FWBLOCK', 1))
# Daemon (run-wide rule on a Waves hook): FREE SOAK = the first E_FREESOAK soaked landings of each fight cost the slice nothing (0 = off).
FREESOAK = int(E('E_FREESOAK', 0))
# INFECTED in the combat deck (critic change 3, measured only): E_BUG Bug cards (0 RAM; when drawn it drains BUG_DRAIN RAM this turn, takes the draw, exhausts).
NBUG = int(E('E_BUG', 0)); BUG_DRAIN = int(E('E_BUGDRAIN', 1))
""")
rep("+ ['Trigger'] * NTRIG + ['Brace'] * NBRACE)", "+ ['Trigger'] * NTRIG + ['Brace'] * NBRACE + ['Bug'] * NBUG)")
rep("refunds=0, trig_kill=0)", "refunds=0, trig_kill=0, bugs=0, free_soak=0, fw_shots=0, fw_blocked=0)")
rep("    wheel = [dict(t=t, hp=SL[t]['hp'], mx=SL[t]['hp'], jam=0) for t in cfg['slices']]\n",
    "    wheel = [dict(t=t, hp=SL[t]['hp'], mx=SL[t]['hp'], jam=0) for t in cfg['slices']]\n"
    "    for chip, i in FW_CHIPS: wheel[i]['fw'] = chip           # B1: Firmware sockets (one chip per slice)\n")
rep("refl=[], noadj=noadj)", "refl=[], noadj=noadj, fsoak=FREESOAK)")
# Bug draw
rep("""        c = rng.choice(st['pile']); st['pile'].remove(c); hand.append(c)
    st['hand'] = sorted(hand)
    cache = sum(1 for sl in st['wheel'] if SL[sl['t']]['role'] == 'cache' and active(sl))
    st['ram'] = turn_ram(st['turn']) + cache + st.get('bank', 0)
""", """        c = rng.choice(st['pile']); st['pile'].remove(c)
        if c == 'Bug': drain += BUG_DRAIN; st['use']['bugs'] += 1; continue      # B1: a Bug takes the draw, drains RAM and exhausts (never in hand or discard)
        hand.append(c)
    st['hand'] = sorted(hand)
    cache = sum(1 for sl in st['wheel'] if SL[sl['t']]['role'] == 'cache' and active(sl))
    st['ram'] = max(0, turn_ram(st['turn']) + cache + st.get('bank', 0) - drain)
""")
rep("""    hand = []
    t = st['turn']
""", """    hand = []; drain = 0
    t = st['turn']
""")
# Firmware shot
rep("        shots = SL[sl['t']]['shots'] * (2 if i in st['oc'] else 1)\n",
    "        shots = (SL[sl['t']]['shots'] + (FW_SHOT if sl.get('fw') == 'shot' else 0)) * (2 if i in st['oc'] else 1)\n"
    "        if sl.get('fw') == 'shot': us['fw_shots'] += FW_SHOT\n")
# Firmware block
rep("        else: ab = min(dmg, SHIELD_BLOCK if SL[sl['t']]['role'] == 'shield' else 1)\n",
    "        else: ab = min(dmg, (SHIELD_BLOCK if SL[sl['t']]['role'] == 'shield' else 1) + (FW_BLOCK if sl.get('fw') == 'block' else 0))\n")
# Daemon free soak
rep("""        soak = min(to_hp, sl['hp']); sl['hp'] -= soak; to_hp -= soak; us['soak_pips'] += soak      # E9 soak: each pip past the block chips the slice instead of your HP
""", """        soak = min(to_hp, sl['hp']); to_hp -= soak; us['soak_pips'] += soak      # E9 soak: each pip past the block chips the slice instead of your HP
        if st.get('fsoak', 0) > 0: st['fsoak'] -= 1; us['free_soak'] += 1    # B1 Daemon FREE SOAK: this soaked landing costs the slice nothing
        else: sl['hp'] -= soak
""")
rep("st['refn'], st['ndraw'])", "st['refn'], st['ndraw'], st.get('fsoak', 0))")
s = s.replace("D:/rc_tmp/combat_concepts/D4_N1", "D:/rc_tmp/combat_concepts/D4_B1")
open(P, 'w').write(s)
for f in ('fast.py', 'fights.py', 'netrun2.py', 'report.py', 'report_tiers.py'):
    p = 'D:/rc_tmp/combat_concepts/D4_B1/' + f; t = open(p).read().replace('D:/rc_tmp/combat_concepts/D4_N1', 'D:/rc_tmp/combat_concepts/D4_B1'); open(p, 'w').write(t)
print('patched')
