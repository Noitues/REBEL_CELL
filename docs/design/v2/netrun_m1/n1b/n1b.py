"""N1b: jack-out placement on composed netruns (pools from N1 + top-up). Regime 'third', tier 1, REST 9."""
import sys, json, random, statistics as stt, math
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1')
import netrun2 as nr
from netrun2 import node_of, paths_from, FIGHT, REWARD, MAXHP, REST_HEAL, SAFETY
H1 = 'D:/rc_tmp/combat_concepts/D4_N1/fights.jsonl'; H2 = 'D:/rc_tmp/combat_concepts/D4_N1b/fights.jsonl'
POLS = ['look', 'greedy', 'novice']
NAME = dict(look='lookahead-2 (good)', greedy='greedy (okay)', novice='novice (bad)')


class Pool2:
    def __init__(self):
        self.d = {}
        for path in (H1, H2):
            for line in open(path):
                try: x = json.loads(line)
                except ValueError: continue
                if x['tag'] != 'base': continue
                self.d.setdefault((x['policy'], x['node']), {})[x['seed']] = x['lost']

    def get(self, pol, node): return [v for s, v in sorted(self.d.get((pol, node), {}).items())]


P = Pool2()
LAST = 6
import os
CREDIT = os.environ.get('N1B_PLAN', 'credit') == 'credit'   # planner counts a possible jack-out as safe (N1 behavior) | 'safe': it plans as if it must fight the final Rack


def make_leave(spec, rackpool, ctx=None):
    """leave(layer, kind, hp) -> bool, evaluated after the node resolves (final Rack excluded)"""
    if spec is None: return None
    t = spec[0]
    if t == 'a':
        X = spec[1]
        return lambda ly, k, hp: k == 'K' and hp < X
    if t == 'b':
        X4, X6 = spec[1], spec[2]
        return lambda ly, k, hp: (k == 'K' and hp < X4) or (ly == LAST and hp < X6)
    if t == 'br':      # layer 6: leave when the chance to die at the final Rack (this policy's own pool) is >= q
        X4, q = spec[1], spec[2]
        srt = sorted(rackpool)

        def risk(hp): return sum(1 for v in srt if v >= hp) / len(srt)
        return lambda ly, k, hp: (k == 'K' and hp < X4) or (ly == LAST and risk(hp) >= q)
    if t == 'bl':      # layer 6: the map prints the final Rack's lineup danger class (tercile of its loss for this policy); leave when P(die | class, hp) >= q
        X4, q = spec[1], spec[2]
        cls = ctx['classes']

        def riskc(hp): return sum(1 for v in cls[ctx['cls']] if v >= hp) / len(cls[ctx['cls']])
        return lambda ly, k, hp: (k == 'K' and hp < X4) or (ly == LAST and riskc(hp) >= q)
    if t == 'c':       # any node after layer 3
        X = spec[1]
        return lambda ly, k, hp: ly >= 4 and hp < X
    if t == 'c2':      # layers 4-5 at X_early, layer 6 at X6
        Xe, X6 = spec[1], spec[2]
        return lambda ly, k, hp: (ly >= 4 and ly < LAST and hp < Xe) or (ly == LAST and hp < X6)
    raise ValueError(spec)


def plan_next(L, cur, hp, mu, chooser, rr, leave):
    nxt = node_of(L, cur)['next'] if cur else [x['id'] for x in L[0]]
    if len(nxt) == 1: return nxt[0]
    if chooser == 'novice':
        def v(nid):
            k = node_of(L, nid)['kind']; rw = REWARD[k]
            if k in ('E', 'K') and hp < 15: rw -= 3
            if k in FIGHT and hp < 9: rw -= 2
            if k == 'H' and hp < 21: rw += 2
            return rw + rr.random() * 0.5
        return max(nxt, key=lambda nid: (v(nid), -nid[1]))
    best = None
    for nid in nxt:
        for p in paths_from(L, nid):
            h = hp; rw = 0.0; ext = False; h_f = None
            for q in p:
                nd = node_of(L, q); k = nd['kind']; rw += REWARD[k]
                if k == 'H': h = min(MAXHP, h + REST_HEAL)
                if k == 'F': h_f = h
                if k in FIGHT: h -= mu[k]
                if CREDIT and leave and k != 'F' and leave(nd['layer'], k, h): ext = True; break
            ok = ext or (h_f >= mu['Fq'] + 1 if 'Fq' in mu and h_f is not None else h >= SAFETY)
            sc = (1 if ok else 0, rw if ok else h, -nid[1])
            if best is None or sc > best[0]: best = (sc, nid)
    return best[1]


def compose(L, hp, draw, mu, chooser, rr, leave, fval=None):
    cur = None; fights = []; exited = None
    rec = dict(extracted=False, ghost_clear=None, ghost_died=None, exit_at=None, exit_hp=None, rack4=False, reached_final=False, hp_final_in=None,
               survived=False, died=False, cleared=False)
    while True:
        cur = plan_next(L, cur, hp, mu, chooser, rr, None if exited else leave)
        n = node_of(L, cur); k = n['kind']
        if k == 'H': hp = min(MAXHP, hp + REST_HEAL)
        elif k in FIGHT:
            if k == 'F': rec['reached_final'] = True; rec['hp_final_in'] = hp
            sn = nr.kind_node(k, nr.adj_in(k, n['adj'], 'third')); lost = fval if k == 'F' else draw(sn)
            fights.append((k, sn, lost, hp)); hp -= lost
            if hp <= 0:
                if exited: rec['ghost_died'] = True; rec['ghost_clear'] = False
                else: rec.update(survived=False, died=True, cleared=False, died_kind=k)
                rec['fights'] = fights; return rec
            if k == 'K': rec['rack4'] = True
        if leave and not exited and k != 'F' and leave(n['layer'], k, hp):
            exited = True
            rec.update(survived=True, died=False, cleared=False, extracted=True, exit_at=('K' if k == 'K' else 'L%d' % n['layer']), exit_hp=hp, exit_kind=k)
        if not n['next']:
            if exited: rec['ghost_clear'] = True; rec['ghost_died'] = False
            else: rec.update(survived=True, died=False, cleared=True)
            rec['fights'] = fights; return rec


def runs(pol, spec, n=1000, seed0=1, pools=None):
    pools = pools or {sn: P.get(pol, sn) for sn in ('N', 'N-', 'E', 'R')}
    a = stt.mean(pools['N']); b = stt.mean(pools['N-'])
    mu = dict(R=a / 3 + 2 * b / 3, E=stt.mean(pools['E']), K=stt.mean(pools['E']), F=stt.mean(pools['R']))
    fq = sorted(pools['R']); mu['Fq'] = fq[int(0.8 * (len(fq) - 1))]
    rk = pools['R']; order = sorted(range(len(rk)), key=lambda i: (rk[i], i)); clsof = {}
    classes = [[], [], []]
    for rank, i in enumerate(order): clsof[i] = rank * 3 // len(rk); classes[clsof[i]].append(rk[i])
    ctx = dict(classes=classes, cls=0)
    leave = make_leave(spec, pools['R'], ctx)
    chooser = 'novice' if pol == 'novice' else 'plan'
    out = []
    for s in range(seed0, seed0 + n):
        rr = random.Random(s * 31 + 5)
        L = nr.gen_map(s, 1, adj_third=True, adj_p=1 / 3)
        fi = rr.randrange(len(rk)); ctx['cls'] = clsof[fi]       # the final Rack's lineup is fixed at launch
        out.append(compose(L, MAXHP, lambda sn: rr.choice(pools[sn]), mu, chooser, rr, leave, rk[fi]))
    return out


def summ(R):
    n = len(R); f = lambda c: round(100 * sum(1 for r in R if c(r)) / n, 1)
    ex = [r for r in R if r['extracted']]
    d = dict(survive=f(lambda r: r['survived']), clear=f(lambda r: r['cleared']), extract=f(lambda r: r['extracted']), died=f(lambda r: r['died']),
             reach_final=f(lambda r: r['reached_final']),
             leave_K=f(lambda r: r['exit_at'] == 'K'), leave_L45=f(lambda r: r['exit_at'] in ('L4', 'L5')), leave_L6=f(lambda r: r['exit_at'] == 'L6'),
             ghost_clear=round(100 * sum(1 for r in ex if r['ghost_clear']) / len(ex)) if ex else None,
             ghost_died=round(100 * sum(1 for r in ex if r['ghost_died']) / len(ex)) if ex else None,
             deaths={k: sum(1 for r in R if r['died'] and r['died_kind'] == k) for k in ('R', 'E', 'K', 'F')})
    return d


def boot(pol, spec, B=20, n=300):
    base = {sn: P.get(pol, sn) for sn in ('N', 'N-', 'E', 'R')}; vs = []
    for b in range(B):
        rb = random.Random(1000 + b); pb = {sn: [rb.choice(v) for _ in v] for sn, v in base.items()}
        R = runs(pol, spec, n, 5000 + b * n, pb); vs.append(100 * sum(r['survived'] for r in R) / n)
    vs.sort(); return (round(vs[int(0.05 * B)]), round(vs[int(0.95 * B) - 1]))


SPECS = [('a', None), ('a', 9)] + \
    [('b', 9, x) for x in (9, 12, 15, 18, 21)] + [('br', 9, q) for q in (0.5, 0.35, 0.25, 0.15)] + [('bl', 9, q) for q in (0.5, 0.35, 0.25, 0.15)] + \
    [('c', x) for x in (6, 9, 12, 15)] + [('c2', 9, x) for x in (12, 15)] + [('c2', 12, 15), ('c2', 12, 18)]
if __name__ == '__main__':
    N = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    pols = sys.argv[2].split(',') if len(sys.argv) > 2 else POLS
    J = {}
    for pol in pols:
        J[pol] = {}
        for sp in SPECS:
            sp2 = None if sp == ('a', None) else sp
            s = summ(runs(pol, sp2, N)); s['ci'] = boot(pol, sp2) if sp[0] in ('a', 'b', 'c', 'bl') else None
            J[pol][json.dumps(sp)] = s
            print(pol, sp, s['survive'], s['clear'], s['extract'], 'L6', s['leave_L6'], 'ghost', s['ghost_clear'], s['deaths'], flush=True)
    json.dump(J, open('D:/rc_tmp/combat_concepts/D4_N1b/n1b_%s_%s.json' % ('_'.join(pols), os.environ.get('N1B_PLAN', 'credit')), 'w'), indent=1)
