"""M5: breach survival with the 7-fight ladder (6 Routers + 1 Elite, ward rests after rung 4 and before the mini-boss Rack, mini-boss Rack, Core), at 0 / 1 / 2 INFECTED,
T4 veteran (task3 model, okay = greedy pools). Chip: each Elite cleared adds a +1 shot chip with probability p; each chip scales later HP loss by f (GDD 6.1: x0.64 at T4).
python breach.py -> breach.json"""
import sys, json, random
sys.dont_write_bytecode = True
import t3
from t3 import pools, ladder, RUNHP, REST


def surv(pl, lad, n=40000, seed=1, p=0.0, f=1.0):
    rr = random.Random(seed); ok = 0; dead = {}
    for _ in range(n):
        hp = RUNHP; died = None; chips = 0
        for node in lad:
            if node == 'H': hp = min(RUNHP, hp + REST); continue
            hp -= rr.choice(pl[node]) * (f ** chips)
            if hp <= 0: died = node; break
            if node == 'E' and p > 0 and rr.random() < p: chips += 1
        if died is None: ok += 1
        else: dead[died] = dead.get(died, 0) + 1
    return round(ok / n, 4), {k: round(v / n, 3) for k, v in sorted(dead.items())}


if __name__ == '__main__':
    out = {}
    for pol in ('greedy', 'look'):
        for k in (0, 1, 2):
            try: pl = pools(pol, k)
            except Exception as e: print(pol, k, 'skip', e); continue
            if not all(pl.values()): continue
            for nf in (5, 7):
                lad = ladder(nf - 1, 1)
                for p, f in ((0.0, 1.0), (0.5, 0.64), (1.0, 0.64), (0.5, 0.80)):
                    s, d = surv(pl, lad, p=p, f=f)
                    out['%s|%d|%dfights|p%.1f|f%.2f' % (pol, k, nf, p, f)] = dict(survive=s, died_at=d)
                    print(pol, k, nf, p, f, s, d, flush=True)
    json.dump(out, open('breach.json', 'w'), indent=1)
