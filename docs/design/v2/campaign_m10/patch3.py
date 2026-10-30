import re
D = 'D:/rc_tmp/combat_concepts/D4_M7/'
def sub(fn, a, b, cnt=1):
    s = open(D + fn).read()
    assert s.count(a) == cnt, (fn, a[:60], s.count(a))
    s = s.replace(a, b); open(D + fn, 'w').write(s)
# ---- m1_core: rank sockets (start chips) and the chip-or-card pick at an Elite / layer-4 Rack win
sub('m1_core.py', "RUNHP = MAXHP ", "CHIPS0 = 0       # M7: +1 shot chips the operative starts the run with (Rank 2 / 3 Firmware sockets), each x CHIP_F\nNCARD = 0        # M7: the first NCARD chip offers this run (Elite / layer-4 Rack wins) are taken as a typed defense card instead of the chip\nRUNHP = MAXHP ")
sub('m1_core.py', "    cur = None; fights = []; exited = False; chips = 0\n", "    cur = None; fights = []; exited = False; chips = CHIPS0; ncard = NCARD\n")
sub('m1_core.py', "                if KCHIP_P >= 1.0 or (KCHIP_P > 0 and rr.random() < KCHIP_P): chips += 1; rec['chips'] = chips; rec['kchips'] = rec.get('kchips', 0) + 1\n            if k == 'E' and not exited and CHIP_P > 0 and rr.random() < CHIP_P: chips += 1; rec['chips'] = chips\n",
    "                if KCHIP_P >= 1.0 or (KCHIP_P > 0 and rr.random() < KCHIP_P):\n                    if ncard > 0: ncard -= 1; rec['cards'] = rec.get('cards', 0) + 1\n                    else: chips += 1; rec['chips'] = chips - CHIPS0; rec['kchips'] = rec.get('kchips', 0) + 1\n            if k == 'E' and not exited and CHIP_P > 0 and rr.random() < CHIP_P:\n                if ncard > 0: ncard -= 1; rec['cards'] = rec.get('cards', 0) + 1\n                else: chips += 1; rec['chips'] = chips - CHIPS0\n")
# ---- m2_core: load the M7 pools too
sub('m2_core.py', "for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M2/t/pools/*.jsonl'):", "for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M2/t/pools/*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M7/t/pools/*.jsonl'):")
print('ok')
