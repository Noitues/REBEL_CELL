"""M7: breach survival (7-fight ladder: 6 Routers with the Adjuster + 1 Elite, ward rests, mini-boss Rack, Genome Core) at 0 / 1 / 2 INFECTED, T4 veteran, okay (greedy),
under the M7 Trigger rule (ring +1 while the Adjuster is on the board): Routers from the new a4_b{k} pools; Elite / mini-Rack / Core from the new Bug-0 pools, with
Bugs 1 / 2 scaled by the old pools' Bug ratio. Chips: Rank 2 / 3 sockets = +2 shot chips from the start (x0.64 each at T4, B1 factor), plus the Elite's chip with p.
python breach7.py -> breach7.json"""
import sys, json, random, glob, statistics as stt
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M6')
import t3
from t3 import ladder, RUNHP, REST
P = {}
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M7/t/pools/a4_*.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        P.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']
L = lambda t, n: [v for _, v in sorted(P.get((t, 'greedy', n), {}).items())]


def pools_new(k):
    old0 = t3.pools('greedy', 0); oldk = t3.pools('greedy', k)
    r = {n: stt.mean(oldk[n]) / stt.mean(old0[n]) for n in ('E', 'R', 'C')}
    return dict(N=L('a4_b%d' % k, 'N'), E=[v * r['E'] for v in L('a4_b0', 'E')], R=[v * r['R'] for v in L('a4_b0', 'R')], C=[v * r['C'] for v in L('a4_core0', 'R')])


def surv(pl, lad, n=40000, seed=1, p=0.0, f=1.0, chips0=0):
    rr = random.Random(seed); ok = 0
    for _ in range(n):
        hp = RUNHP; died = False; chips = chips0
        for node in lad:
            if node == 'H': hp = min(RUNHP, hp + REST); continue
            hp -= rr.choice(pl[node]) * (f ** chips)
            if hp <= 0: died = True; break
            if node == 'E' and p > 0 and rr.random() < p: chips += 1
        ok += not died
    return round(ok / n, 4)


if __name__ == '__main__':
    out = {}; lad = ladder(6, 1)
    for src in ('old', 'new'):
        for k in (0, 1, 2):
            pl = t3.pools('greedy', k) if src == 'old' else pools_new(k)
            out['%s|%d|means' % (src, k)] = {n: round(stt.mean(v), 2) for n, v in pl.items()}
            for p, c0 in ((0.5, 0), (1.0, 0), (0.5, 2), (1.0, 2), (1.0, 1)):
                s = surv(pl, lad, p=p, f=0.64, chips0=c0); out['%s|%d|p%.1f|s%d' % (src, k, p, c0)] = s
                print(src, k, 'elite chip p', p, 'sockets', c0, s, flush=True)
    json.dump(out, open('D:/rc_tmp/combat_concepts/D4_M7/breach7.json', 'w'), indent=1)
