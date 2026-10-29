"""M2 task 3: tier tuning for Q6. python m2_task3.py screen   -> the lever screen (vet builds, N and N- pools)
                                   python m2_task3.py table CFG3 CFG4 [LABEL] -> the GDD 11.5 style table for the picked T3 / T4 lever configs (needs sv / ss pools with E, R)"""
import sys, json, math, statistics as stt
import m2_core as M, m1_core as C

ALL = M.ALL
CFG = {'A': 'wave units 2, width 4 (the T2 wave)', 'B': 'wave units 2, width 5', 'C': 'wave units 2, width 6', 'D': 'wave units 3, width 4',
       'E': 'wave units 3, width 5 (the M1 T3)', 'F': 'wave units 3, width 6 (the M1 T4)', 'G': 'wave units 3, width 5, climax width 5', 'H': 'wave units 3, width 6, climax width 5'}


def pl(tag, pol='greedy'): return {nd: [ALL[(tag, pol, nd)][s] for s in sorted(ALL[(tag, pol, nd)])] for nd in ('N', 'N-', 'E', 'R') if (tag, pol, nd) in ALL}


def se(v): return stt.pstdev(v) / math.sqrt(len(v)) if len(v) > 1 else 0.0


def normal(p): return p['N'] and (stt.mean(p['N']) / 3 + 2 * stt.mean(p['N-']) / 3)


def normal_se(p): return math.sqrt((se(p['N']) / 3) ** 2 + (2 * se(p['N-']) / 3) ** 2)


T1 = pl('m1'); T1N = normal(T1)


def tags_for(T, c, kind):
    """pool tag for tier T (3 / 4), lever config c, kind vet | start; the M1 pools stand in for the M1 configs"""
    if kind == 'vet':
        if c == 'E' and T == 3: return 'v3t3'
        if c == 'F' and T == 4: return 'v4t4'
        return 'sv%d%s' % (T, c)
    if c == 'E' and T == 3: return 's3t3'
    if c == 'F' and T == 4: return 's4t4'
    return 'ss%d%s' % (T, c)


def screen():
    rows = []
    print('T1 greedy normal %.2f (N %d, N- %d)' % (T1N, len(T1['N']), len(T1['N-'])))
    print('T2 start s2t2 %.2f x%.2f; T2 veteran v2t2 %.2f x%.2f' % (normal(pl('s2t2')), normal(pl('s2t2')) / T1N, normal(pl('v2t2')), normal(pl('v2t2')) / T1N))
    out = {}
    for T in (3, 4):
        for c in 'ABCDEFGH':
            tag = tags_for(T, c, 'vet'); p = pl(tag)
            if 'N' not in p or 'N-' not in p: continue
            n = normal(p); out['%d%s' % (T, c)] = dict(tag=tag, normal=n, ratio=n / T1N, se=normal_se(p), nN=len(p['N']), nNm=len(p['N-']))
            print('T%d vet %s %-44s %.2f  x%.2f  (SE %.2f, n %d/%d)  %s' % (T, c, CFG[c], n, n / T1N, normal_se(p), len(p['N']), len(p['N-']), 'IN BAND' if 1.2 <= n / T1N <= 1.4 else ''))
    json.dump(out, open('task3_screen.json', 'w'), indent=1)


def survival(tag, hp, n=2000, jack=None):
    p = {nd: v for nd, v in pl(tag).items()}
    sp = M.spec_for(tag)
    C.RUNHP = hp; plz = C.pools_for('greedy', sp, ALL)
    R = C.runs('greedy', plz, jack, n, ghost=False); s = C.summ(R)
    ci = boot(plz, jack); C.RUNHP = 30
    return s, ci


def boot(plz, jack, B=20, n=300):
    import random
    vs = []
    for b in range(B):
        rb = random.Random(1000 + b); pb = {sn: [rb.choice(v) for _ in v] for sn, v in plz.items()}
        vs.append(C.pct(C.runs('greedy', pb, jack, n, 5000 + b * n, ghost=False), lambda r: r['survived']))
    vs.sort(); return (vs[1], vs[-2])


def table(c3, c4, label):
    rows = []
    def row(name, tag, hp, ref=None, step_from=None):
        p = pl(tag); n = normal(p); full = all(k in p and p[k] for k in ('N', 'N-', 'E', 'R'))
        d = dict(name=name, tag=tag, normal=n, pct=100 * n / 30, ratio=n / T1N, se=normal_se(p), n={k: len(v) for k, v in p.items()})
        if full:
            d['E'] = stt.mean(p['E']); d['R'] = stt.mean(p['R'])
            s, ci = survival(tag, hp); d['surv'] = s['survive']; d['ci'] = ci
            s2, ci2 = survival(tag, hp, jack=(9, 9)); d['jsurv'] = s2['survive']; d['jclear'] = s2['clear']
        return d
    res = dict(t1=row('T1', 'm1', 30), t2s=row('T2 start', 's2t2', 30), t2v=row('T2 veteran', 'v2t2', 31),
               t3s=row('T3 start', tags_for(3, c3, 'start'), 30), t3v=row('T3 veteran', tags_for(3, c3, 'vet'), 32),
               t4s=row('T4 start', tags_for(4, c4, 'start'), 30), t4v=row('T4 veteran', tags_for(4, c4, 'vet'), 33))
    json.dump(res, open('task3_table_%s.json' % label, 'w'), indent=1)
    w = ['| Tier | Levers | Greedy pips per normal fight (starting deck) | Step | Survival (start) | Typical veteran | Veteran vs T1 | Survival (veteran; with jack out / clear) |', '|---|---|---|---|---|---|---|---|']
    lev = {'t1': 'E12 (Router climax 2 units, width 3)', 't2': 'Normal climax 3 units, width 6, no Halo', 't3': CFG[c3], 't4': CFG[c4]}
    prev = None
    for t in ('t1', 't2', 't3', 't4'):
        s = res[t + 's'] if t != 't1' else res['t1']; v = res.get(t + 'v')
        step = '' if prev is None else 'x%.2f' % (s['normal'] / prev); prev = s['normal']
        sv = '%.0f %%' % s['surv'] if 'surv' in s else 'n/a'
        vet = '%.2f' % v['normal'] if v else ''
        vr = 'x%.2f' % v['ratio'] if v else ''
        vs = ('%.0f %% (CI %g-%g; jack out %.0f %% / %.0f %%)' % (v['surv'], v['ci'][0], v['ci'][1], v['jsurv'], v['jclear'])) if v and 'surv' in v else ('n/a' if v else '')
        w.append('| %s | %s | %.2f (x%.2f) | %s | %s | %s | %s | %s |' % (t.upper(), lev[t], s['normal'], s['ratio'], step, sv, vet, vr, vs))
    open('task3_table_%s.md' % label, 'w').write('\n'.join(w) + '\n'); print('\n'.join(w))


if __name__ == '__main__':
    if sys.argv[1] == 'screen': screen()
    else: table(sys.argv[2], sys.argv[3], sys.argv[4] if len(sys.argv) > 4 else 'pick')
