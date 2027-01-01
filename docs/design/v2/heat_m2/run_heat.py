"""python run_heat.py PART NCAMP NBANK ; PART = sweep | agency | bugs ; writes heat_PART.json"""
import sys, json, time
import m2_heat as H
part, ncamp, nbank = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
RS = (10, 12, 13, 14, 15, 16, 18, 20, 25)
out = {}; t0 = time.time()
if part == 'bugs':
    bank = H.Bank(nbank, 'm1', {0: 'm1', 1: 'gb1t1', 2: 'gb2t1'})
else:
    bank = H.Bank(nbank, 'm1')
for mname in H.MIXES:
    for R in RS:
        if part == 'sweep':
            out[f'{mname}|{R}|plan'] = H.run_variant(bank, mname, ncamp, R=R)
            out[f'{mname}|{R}|nobackstop'] = H.run_variant(bank, mname, ncamp, R=R, backstop=999)
        elif part == 'agency':
            for mode in ('careful', 'plan', 'hungry'):
                out[f'{mname}|{R}|{mode}'] = H.run_variant(bank, mname, ncamp, R=R, mode=mode)
                out[f'{mname}|{R}|{mode}|elite2'] = H.run_variant(bank, mname, ncamp, R=R, mode=mode, elite_h=2)
                out[f'{mname}|{R}|{mode}|k2'] = H.run_variant(bank, mname, ncamp, R=R, mode=mode, k_heat=2)
        elif part == 'bugs':
            for b in ('managed', 'unmanaged'):
                out[f'{mname}|{R}|{b}'] = H.run_variant(bank, mname, ncamp, R=R, bugs=b)
        print(part, mname, R, round(time.time() - t0), 's', flush=True)
json.dump(out, open(f'heat_{part}.json', 'w'), indent=1)
