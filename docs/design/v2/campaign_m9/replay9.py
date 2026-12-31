"""replay helper for selftest9: python replay9.py DIR N -> prints the M8-pick campaigns (careful / plan / hungry) run with DIR's code as JSON"""
import sys, os, json, copy
sys.dont_write_bytecode = True
os.environ['M8_T3'] = 'h12'
d = sys.argv[1]; n = int(sys.argv[2]); sys.path.insert(0, d); os.chdir(d)
import campaign as CP, m7run as R7, h
Y = [c for c in json.load(open('D:/rc_tmp/combat_concepts/D4_M9/cfg8n.json')) if c['name'] == 'Y_le1_29_35_sp50'][0]
lev = dict(R7.M5); lev.update(Y['lever_set'])
cfg = dict(R7.BASE_CFG); cfg.update(Y['cfg'])
CP.CFG.update({k: (tuple(v) if k == 'PLAN' else ({int(a): b for a, b in v.items()} if k in ('RACK_SCH', 'RACK_H') else v)) for k, v in cfg.items()})
bank = CP.Bank(CP.CFG['NBANK'], chip_p=1.0, kchip_p=1.0, m7=True, capbase=2)
keep = ('outcome', 'runs', 'raids', 'deaths', 'home_hits', 'cleans', 'wounds', 'heat', 'inf', 'tiers', 'chips', 'ncards', 'owned')
for m in ('careful', 'plan', 'hungry'):
    cs = h.campaigns(n, m, bank, dict(lev), {int(k): v for k, v in Y['bp'].items()})
    print(json.dumps([{k: c[k] for k in keep} for c in cs], sort_keys=True))
