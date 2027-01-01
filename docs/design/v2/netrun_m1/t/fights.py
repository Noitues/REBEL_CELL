"""E12b fight pool: python fights.py TAG POLICY NODE N0 N1 PROCS
Plays fight seeds N0..N1-1 of NODE ('N', 'E', 'K', 'R'; trailing '-' = no Adjuster) with POLICY (greedy | look | look3 | novice | strong) at hp 999.
Env E_* picks the rule (read at import). Only the parent writes: pools/TAG.jsonl, one line per fight (tag, policy, node, seed, lost, nturns, win, sets, hidechk, cards)."""
import sys, os, json, time
HERE = 'D:/rc_tmp/combat_concepts/D4_M1/t'
sys.path.insert(0, HERE)
import sim, fast
from multiprocessing import Pool


def one(a):
    policy, seed, node = a
    t0 = time.time(); del fast.SETSTAT[:]; del fast.HIDECHK[:]
    f = fast.play_fight(('E', seed, policy, 0, 999, node))
    return dict(policy=policy, node=node, seed=seed, lost=f['lost'], nturns=f['nturns'], win=f['win'], sets=sum(fast.SETSTAT), setd=len(fast.SETSTAT),
                hidechk=all(fast.HIDECHK), cards=[t['cards'] for t in f['turns']], secs=round(time.time() - t0, 1))


if __name__ == '__main__':
    tag, policy, node, n0, n1, procs = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5]), int(sys.argv[6])
    env = {k: v for k, v in os.environ.items() if k.startswith('E_')}
    os.makedirs(HERE + '/pools', exist_ok=True); t0 = time.time()
    with Pool(procs) as p:
        for r in p.imap_unordered(one, [(policy, s, node) for s in range(n0, n1)], chunksize=1):
            r['tag'] = tag; r['env'] = env
            with open(f'{HERE}/pools/{tag}.jsonl', 'a') as fh: fh.write(json.dumps(r) + '\n')
    print(f'{tag} {policy} {node} {n0}-{n1}: {round(time.time() - t0)}s', flush=True)
