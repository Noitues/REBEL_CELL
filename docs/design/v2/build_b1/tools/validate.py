"""composition check: replay pool fights at a real run HP and compare with the hp-999 pool result.
python tools/validate.py POLICY NODE N HP [PROCS]  -> for seeds 1..N: (lost at 999 >= HP) must equal (the fight at HP is lost),
and when the fight is won the HP lost must be identical."""
import sys, os, json
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1')
import sim, fast
from multiprocessing import Pool


def one(a):
    pol, seed, node, hp = a
    f1 = fast.play_fight(('E', seed, pol, 0, 999, node)); f2 = fast.play_fight(('E', seed, pol, 0, hp, node))
    return seed, f1['lost'], f2['lost'], f2['hp'] > 0 and f2['win']


if __name__ == '__main__':
    pol, node, n, hp = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]); procs = int(sys.argv[5]) if len(sys.argv) > 5 else 2
    with Pool(procs) as p: res = p.map(one, [(pol, s, node, hp) for s in range(1, n + 1)], chunksize=1)
    bad = [r for r in res if (r[1] < hp) != r[3] or (r[3] and r[1] != r[2])]
    print(f'validate {pol} {node} hp {hp}: {n} fights, deaths at hp {sum(1 for r in res if not r[3])}, mismatches {len(bad)} {bad[:5]}', flush=True)
    with open('D:/rc_tmp/combat_concepts/D4_N1/validate.txt', 'a') as fh:
        fh.write(f'{pol} {node} hp{hp} n{n} deaths {sum(1 for r in res if not r[3])} mismatches {len(bad)} {bad[:5]}\n')
