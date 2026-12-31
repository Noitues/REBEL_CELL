"""M8: breach survival (T4 veteran, okay=greedy, Elite chip p 0.5 x0.64: the chip capacity never binds at the breach, one Elite = one chip) for lever combos:
(a) full-ring T4 waves (pools w6_*), (d) Adjuster HP 12 (pools h12_*), (b) Core HP +25 % (Core loss x1.25), (c) 8 fights (ladder(7,1)).
python breach8.py -> breach8.json"""
import sys, json, random, glob, itertools, statistics as stt
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M6')
import t3
from t3 import ladder, RUNHP, REST
P = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M7/t/pools/a4_*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M8/t/pools/*.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        P.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']
L = lambda t, n: [v for _, v in sorted(P.get((t, 'greedy', n), {}).items())]
PRE = {'m7': ('a4_b%d', 'a4_core0'), 'w6': ('w6_b%d', 'w6_core0'), 'h12': ('h12_b%d', 'h12_core0'), 'wh': ('wh_b%d', 'wh_core0')}


def pools_for(src, k, core_x=1.0):
    nb, core = PRE[src]; old0 = t3.pools('greedy', 0); oldk = t3.pools('greedy', k)
    r = {n: stt.mean(oldk[n]) / stt.mean(old0[n]) for n in ('E', 'R', 'C')}
    b0 = nb % 0
    return dict(N=L(nb % k, 'N'), E=[v * r['E'] for v in L(b0, 'E')], R=[v * r['R'] for v in L(b0, 'R')], C=[v * r['C'] * core_x for v in L(core, 'R')])


def surv(pl, lad, n=40000, seed=1, p=0.5, f=0.64, hp0=RUNHP):
    rr = random.Random(seed); ok = 0
    for _ in range(n):
        hp = hp0; died = False; chips = 0
        for node in lad:
            if node == 'H': hp = min(hp0, hp + REST); continue
            hp -= rr.choice(pl[node]) * (f ** chips)
            if hp <= 0: died = True; break
            if node == 'E' and p > 0 and rr.random() < p: chips += 1
        ok += not died
    return round(ok / n, 4)


def table(srcs=('m7', 'w6', 'h12', 'wh')):
    out = {}
    for src in srcs:
        if not all(L(PRE[src][0] % k, 'N') for k in (0, 1, 2)) or not L(PRE[src][1], 'R'): continue
        for core_x, nf in itertools.product((1.0, 1.25), (7, 8)):
            lad = ladder(nf - 1, 1)
            out['%s|core%.2f|f%d' % (src, core_x, nf)] = {k: surv(pools_for(src, k, core_x), lad) for k in (0, 1, 2)}
    return out


if __name__ == '__main__':
    o = table()
    for k, v in o.items(): print(k, v)
    json.dump(o, open('breach8.json', 'w'), indent=1)
