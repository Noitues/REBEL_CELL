"""replay helper for selftest10: python replay10.py DIR N -> prints the M9 pick (cfg9b R_B_rack80) campaigns (careful / plan / hungry / good) run with
DIR's code as JSON (the M10 'm10' metrics key dropped, so the M9 code and the M10 code with every M10 lever off can be compared)"""
import sys, os, json, copy
sys.dont_write_bytecode = True
os.environ['M8_T3'] = 'h12'
d = sys.argv[1]; n = int(sys.argv[2]); sys.path.insert(0, d); os.chdir(d)
import campaign as CP, m7run as R7, h
P = [c for c in json.load(open('D:/rc_tmp/combat_concepts/D4_M9/cfg9b.json')) if c['name'] == 'R_B_rack80'][0]
lev = dict(R7.M5); lev.update(P['lever_set'])
cfg = dict(R7.BASE_CFG); cfg.update(P['cfg'])
CP.CFG.update({k: (tuple(v) if k in ('PLAN', 'JACK', 'STAR_W') else ({int(a): b for a, b in v.items()} if k in ('RACK_SCH', 'RACK_H') else v)) for k, v in cfg.items()})
for m in ('careful', 'plan', 'hungry', 'good'):
    bank = CP.Bank(CP.CFG['NBANK'], chip_p=1.0, kchip_p=1.0, m7=True, capbase=2, good=(m == 'good'))
    cs = h.campaigns(n, m, bank, dict(lev), {int(k): v for k, v in P['bp'].items()})
    for c in cs: c.pop('m10', None)
    print(json.dumps(cs, sort_keys=True, default=str))
