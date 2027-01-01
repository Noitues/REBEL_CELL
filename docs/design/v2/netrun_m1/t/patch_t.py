"""M1 patch: N1 tier table (E_TIER) + B1 hooks (Firmware shot/block chips, Daemon FREE SOAK) on the E12b sim. Defaults off = E12b unchanged."""
P = 'D:/rc_tmp/combat_concepts/D4_M1/t/sim.py'
s = open(P, encoding='utf-8').read()
def rep(a, b, n=1):
    global s
    assert s.count(a) == n, (a, s.count(a)); s = s.replace(a, b)
rep("HERE = os.path.dirname(os.path.abspath(__file__))\nE = os.environ.get\n", """HERE = os.path.dirname(os.path.abspath(__file__))
E = os.environ.get
# N1: per-tier combat table. E_TIER=k sets these knob defaults; an explicit E_* in the environment still wins. T1 = E12 (set by the caller's env).
TIER = int(E('E_TIER', 1))
TIER_TABLE = {1: {},
              2: {'E_NODEN': '0,0,10,3,6,0'},                                             # T2: normal climax 3 units / width 6 (no Ring)
              3: {'E_NODEN': '0,0,10,3,6,0', 'E_WU': '3', 'E_WMAX': '5'},                 # T3: + waves of 3 units / width 5 (every node)
              4: {'E_NODEN': '0,0,10,3,6,0', 'E_WU': '3', 'E_WMAX': '6'}}                 # T4: + waves of 3 units / full ring (every node)
for _k, _v in TIER_TABLE[TIER].items(): os.environ.setdefault(_k, _v)
""")
rep("\nWHEEL = E('E_WHEEL', 'Breaker')\n", """\nWHEEL = E('E_WHEEL', 'Breaker')
# ---- B1 build hooks (all off by default) ----
FW_CHIPS = [(c.split(':')[0], int(c.split(':')[1])) for c in E('E_FW', '').split(',') if c]
FW_SHOT = int(E('E_FWSHOT', 1)); FW_BLOCK = int(E('E_FWBLOCK', 1))
FREESOAK = int(E('E_FREESOAK', 0))
""")
rep("refunds=0, trig_kill=0)", "refunds=0, trig_kill=0, free_soak=0, fw_shots=0)")
rep("    wheel = [dict(t=t, hp=SL[t]['hp'], mx=SL[t]['hp'], jam=0) for t in cfg['slices']]\n",
    "    wheel = [dict(t=t, hp=SL[t]['hp'], mx=SL[t]['hp'], jam=0) for t in cfg['slices']]\n    for chip, i in FW_CHIPS: wheel[i]['fw'] = chip\n")
rep("noadj=noadj)", "noadj=noadj, fsoak=FREESOAK)")
rep("        shots = SL[sl['t']]['shots'] * (2 if i in st['oc'] else 1)\n",
    "        shots = (SL[sl['t']]['shots'] + (FW_SHOT if sl.get('fw') == 'shot' else 0)) * (2 if i in st['oc'] else 1)\n        if sl.get('fw') == 'shot': us['fw_shots'] += FW_SHOT\n")
rep("        else: ab = min(dmg, SHIELD_BLOCK if SL[sl['t']]['role'] == 'shield' else 1)\n",
    "        else: ab = min(dmg, (SHIELD_BLOCK if SL[sl['t']]['role'] == 'shield' else 1) + (FW_BLOCK if sl.get('fw') == 'block' else 0))\n")
rep("        soak = min(to_hp, sl['hp']); sl['hp'] -= soak; to_hp -= soak; us['soak_pips'] += soak",
    "        soak = min(to_hp, sl['hp']); to_hp -= soak; us['soak_pips'] += soak\n        if st.get('fsoak', 0) > 0: st['fsoak'] -= 1; us['free_soak'] += 1    # B1 Daemon FREE SOAK: this soaked landing costs the slice nothing\n        else: sl['hp'] -= soak")
rep("st['refn'], st['ndraw'], st.get('twp', 0))", "st['refn'], st['ndraw'], st.get('twp', 0), st.get('fsoak', 0))")
open(P, 'w', encoding='utf-8').write(s); print('patched')
