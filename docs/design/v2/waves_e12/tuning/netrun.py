"""E11 netrun census. python tuning/netrun.py TAG MODE NG NL NN NS N3
MODE 'fight': standalone fights at full RUN HP, nodes N / E / R (NG greedy, NL lookahead-2, NN novice, NS rollouts, N3 lookahead-3 seeds each; E and R get half, rounded up).
MODE 'run': whole netruns (HP carries over, heals per E_HEAL); NG / NL / NN / NS / N3 = netruns per policy.
Appends one JSON line to tuning/results12.jsonl and prints a one-line summary."""
import sys, os, json, time
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_E12'); sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_E12/tuning')
import sim, fast
from multiprocessing import Pool
OUT = 'D:/rc_tmp/combat_concepts/D4_E12/tuning/results12.jsonl'
POL = [('greedy', 'greedy'), ('look', 'look'), ('novice', 'novice'), ('strong', 'strong'), ('look3', 'look3')]


def one_fight(a):
    policy, seed, node = a
    return fast.play_fight(('E', seed, policy, 0, None, node))


def one_run(a):
    policy, rs = a
    res = sim.play_netrun(rs, lambda fs, hp, node: fast.play_fight(('E', fs, policy, 0, hp, node)))
    for f in res['fights']: f['win'] = f['win'] and f['hp'] > 0
    return policy, res


def node_stats(F):
    out = {}
    for nd in ('N', 'E', 'R'):
        X = [f for f in F if f['node'] == nd]
        if not X: continue
        out[nd] = dict(n=len(X), lost=round(sum(f['lost'] for f in X) / len(X), 2), lost_pct=round(100 * sum(f['lost'] for f in X) / len(X) / sim.MAXHP, 1),
                       turns=round(sum(f['nturns'] for f in X) / len(X), 2), win=round(100 * sum(f['win'] for f in X) / len(X)),
                       zero=round(100 * sum(1 for f in X if f['lost'] == 0) / len(X)))
    return out


if __name__ == '__main__':
    tag, mode = sys.argv[1], sys.argv[2]; ns_ = [int(x) for x in sys.argv[3:8]] + [0] * 5
    procs = int(os.environ.get('E_PROCS', 6)); t0 = time.time(); out = dict(tag=tag, mode=mode)
    with Pool(procs) as p:
        if mode == 'fight':
            jobs = []
            for (pk, pol), n in zip(POL, ns_):
                for nd, m in (('N', n), ('E', (n + 1) // 2), ('R', (n + 1) // 2)):
                    jobs += [(pol, s, nd) for s in range(1, m + 1)] if n else []
            res = p.map(one_fight, jobs, chunksize=1)
            by = {pk: [f for (pol, s, nd), f in zip(jobs, res) if pol == pk] for pk, _ in POL}
            runs = {}
        else:
            jobs = [(pol, rs) for (pk, pol), n in zip(POL, ns_) for rs in range(1, n + 1)]
            res = p.map(one_run, jobs, chunksize=1)
            by = {pk: [f for pol, r in res if pol == pk for f in r['fights']] for pk, _ in POL}
            runs = {pk: [r for pol, r in res if pol == pk] for pk, _ in POL}
    g = by['greedy']
    gN = [f for f in g if f['node'] == 'N']
    summ = {} if not g else fast.summarize(gN or g, [f for f in by['look'] if f['node'] == 'N'] or g[:1], [], [f for f in by['strong'] if f['node'] == 'N'],
                          [f for f in by['novice'] if f['node'] == 'N'], [f for f in by['look3'] if f['node'] == 'N'])
    out['summary'] = summ
    out['nodes'] = {pk: node_stats(F) for pk, F in by.items() if F}
    out['cards_all'] = {pk: fast.cw([t for f in F for t in f['turns']]) for pk, F in by.items() if F}
    if runs:
        out['runs'] = {pk: dict(n=len(R), survive=round(100 * sum(r['survived'] for r in R) / len(R)), hp_end=round(sum(max(0, r['hp_end']) for r in R if r['survived']) / max(1, sum(r['survived'] for r in R)), 1),
                                fights=round(sum(len(r['fights']) for r in R) / len(R), 2), healed=round(sum(r['healed'] for r in R) / len(R), 2),
                                died_at={str(i): sum(1 for r in R if not r['survived'] and len(r['fights']) == i + 1) for i in range(6)})
                       for pk, R in runs.items() if R}
    out['cost'] = dict(sim.COST); out['maxhp'] = sim.MAXHP; out['nodes_cfg'] = dict(N=sim.NODE_N, E=sim.ELITE, R=sim.RACK)
    out['secs'] = round(time.time() - t0); out['env'] = {k: v for k, v in os.environ.items() if k.startswith('E_')}
    open(OUT, 'a').write(json.dumps(out) + '\n')
    line = f"{tag} [{mode}] HP {sim.MAXHP} NW {sim.NWAVES}:"
    for pk, nd in out['nodes'].items():
        line += f" | {pk} " + ' '.join(f"{k}:{v['lost']}p/{v['lost_pct']}%/t{v['turns']}/w{v['win']}" for k, v in nd.items())
        if runs and pk in out['runs']: line += f" SURV {out['runs'][pk]['survive']}%"
    cg = out['cards_all'].get('greedy', {})
    if summ: line += f" | real {summ['real_new']:.0%} fv {summ['fv_outcome']:.0%} capped {summ['capped']}/{summ['n_g']} | Trig {cg.get('Trigger', 0):.0%} min {min(cg.items(), key=lambda x: x[1]) if cg else ''} | {out['secs']}s"
    print(line, flush=True)
