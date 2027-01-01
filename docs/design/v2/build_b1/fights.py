"""N1 fight pool: python fights.py TAG POLICY NODE N0 N1 [PROCS]
Plays fight seeds N0..N1-1 of NODE ('N', 'E', 'R'; trailing '-' = no Adjuster) with POLICY (greedy | look | novice) at hp 999 (nobody dies
mid-fight; the netrun composer applies run HP). Env E_* picks the variant (E_TIER, E_HEATLVL, raw knobs). Appends one JSON line per fight to
fights.jsonl: tag, policy, node, seed, lost (HP the fight costs), nturns, win (lineup cleared or Adjuster killed), adjkill."""
import sys, os, json, time
HERE = 'D:/rc_tmp/combat_concepts/D4_B1'
sys.path.insert(0, HERE)
import sim, fast
from multiprocessing import Pool
OUT = HERE + '/fights_' + os.environ.get('B1_Q', 'x') + '.jsonl'     # B1: one file per queue (no concurrent appends)


def one(a):
    policy, seed, node = a
    t0 = time.time()
    f = fast.play_fight(('E', seed, policy, 0, 999, node))
    return dict(policy=policy, node=node, seed=seed, lost=f['lost'], nturns=f['nturns'], win=f['win'], adjkill=f['adjkill'] and not node.endswith('-'),
                secs=round(time.time() - t0, 1))


if __name__ == '__main__':
    tag, policy, node, n0, n1 = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
    try: skip = open(HERE + '/skip_tags.txt').read().split()     # queued probes dropped after a result made them moot
    except OSError: skip = []
    if tag in skip: print(f'{tag} {policy} {node}: skipped (skip_tags.txt)', flush=True); sys.exit(0)
    procs = int(sys.argv[6]) if len(sys.argv) > 6 else 2
    env = {k: v for k, v in os.environ.items() if k.startswith('E_')}
    t0 = time.time()
    with Pool(procs) as p:
        for r in p.imap_unordered(one, [(policy, s, node) for s in range(n0, n1)], chunksize=1):
            r['tag'] = tag; r['env'] = env
            with open(OUT, 'a') as fh: fh.write(json.dumps(r) + '\n')
    print(f'{tag} {policy} {node} {n0}-{n1}: {round(time.time() - t0)}s', flush=True)
