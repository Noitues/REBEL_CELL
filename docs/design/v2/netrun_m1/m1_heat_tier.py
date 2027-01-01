"""M1 task 3 sensitivity: netrun visits by tier from the tier pools (okay = greedy): starting deck at every tier, or the B1 veteran at T2-T4. python m1_heat_tier.py [NCAMP] [BANK]"""
import sys, json, glob
sys.argv = [sys.argv[0]] + sys.argv[1:3]
import m1_core as C, m1_heat as H
TP = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M1/t/pools/*.jsonl'):
    for line in open(fn):
        x = json.loads(line); TP.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']
ALL = dict(C.P); ALL.update(TP)
SETS = {'start deck at every tier': {1: ('m1', 30), 2: ('s2t2', 30), 3: ('s3t3', 30), 4: ('s4t4', 30)},
        'B1 veteran at T2-T4': {1: ('m1', 30), 2: ('v2t2', 31), 3: ('v3t3', 32), 4: ('v4t4', 33)}}


class TierBank:
    def __init__(self, n, tags):
        self.b = {}
        for t, (tag, hp) in tags.items():
            spec = {'N': tag, 'N-': tag, 'E': tag, 'K': tag + ':E', 'R': tag}
            C.RUNHP = hp; b = H.Bank.__new__(H.Bank); b.pools = C.pools_for('greedy', spec, ALL); b.d = {}
            for adj_p, name in ((1 / 3, 'third'), (2 / 3, 'two')):
                for xe in (0, 1, 2):
                    b.d[(name, xe)] = C.runs('greedy', b.pools, (9, 9), n, 1 + 10000 * xe + (0 if name == 'third' else 5000), adj_p, 25.0 * xe, ghost=False)
            self.b[t] = b
        C.RUNHP = 30

    def draw(self, rng, heat, xe, tier=1):
        return self.b[tier].draw(rng, heat, xe)


if __name__ == '__main__':
    out = {}
    for sname, tags in SETS.items():
        tb = TierBank(H.BANK, tags)
        out[sname] = {t: {k: C.summ(v) for k, v in [('third|0', b.d[('third', 0)])]}['third|0'] for t, b in tb.b.items()}
        for mname in H.MIXES:
            for lname, kw in (('baseline', {}), ('c_both', dict(lever_a=True, lever_b=True))):
                key = f'{sname}|{mname}|{lname}'
                out[key] = H.run_variant(tb, mname, quota=False, **kw)
                print(key, 'final', out[key]['final'], 'first', out[key]['first'], 'raids', out[key]['raids'], 'deaths', out[key]['deaths'], flush=True)
    json.dump(out, open('heat_tier.json', 'w'), indent=1)
