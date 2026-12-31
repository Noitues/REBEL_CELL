"""N1 patch B: E_TIER preset hook (the tier table sets knob defaults; an explicit E_* env still wins) and E_HEATCLX (Heat / ICE lever:
every climax gains this many units and this much width cap, capped at the full ring). Defaults leave E11 unchanged."""
p = 'D:/rc_tmp/combat_concepts/D4_N1/sim.py'
s = open(p, encoding='utf-8').read()


def rep(a, b, n=1):
    global s
    assert s.count(a) == n, (a, s.count(a)); s = s.replace(a, b)


rep("""HERE = os.path.dirname(os.path.abspath(__file__))
E = os.environ.get
""", """HERE = os.path.dirname(os.path.abspath(__file__))
E = os.environ.get
# N1: per-tier combat table (critic change 3). E_TIER=k sets these knob defaults; an explicit E_* in the environment still wins. T1 = E11.
TIER = int(E('E_TIER', 1))
TIER_TABLE = {1: {}, 2: {}, 3: {}, 4: {}}
for _k, _v in TIER_TABLE[TIER].items(): os.environ.setdefault(_k, _v)
""")
rep("""RACK = _node(E('E_RACK', '1,0,10,3,6,30'))      # Server Rack (the last node, elite strength): the Elite plus one extra wave
""", """RACK = _node(E('E_RACK', '1,0,10,3,6,30'))      # Server Rack (the last node, elite strength): the Elite plus one extra wave
HEAT_CLX = int(E('E_HEATCLX', 0))                 # N1 Heat / ICE lever (C8): every climax +HEAT_CLX units and +HEAT_CLX width cap (cap 6)
HEAT_CLW = int(E('E_HEATCLW', 0))                 # N1 alternative: every climax +HEAT_CLW width cap only (cap 6)
if HEAT_CLX or HEAT_CLW:
    NODE_N, ELITE, RACK = [(xw, g_, ah, cu + HEAT_CLX, min(6, cw + HEAT_CLX + HEAT_CLW), rp) for (xw, g_, ah, cu, cw, rp) in (NODE_N, ELITE, RACK)]
""")
open(p, 'w', encoding='utf-8').write(s); print('ok')
