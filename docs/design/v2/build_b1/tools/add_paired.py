p='D:/rc_tmp/combat_concepts/D4_B1/b1_report.py'; s=open(p).read()
a="def one(tag):"
b='''def seeds_of(tags, pol):
    o = {}
    for sn, key in (('N', 'N'), ('N-', 'N'), ('E', 'E'), ('R', 'R')):
        d = {}
        for tag in tags[key]: d.update(R.P.d.get((tag, pol, sn), {}))
        o[sn] = d
    return o


def paired(a, b):
    """same fight seeds (same lineup, rotation and Adjuster schedule; only the draws and the build differ): (this mix, reference mix, x, n N / N-),
    plus per node kind; None when a kind has no shared seed"""
    out = {}
    for sn in ('N', 'N-', 'E', 'R'):
        sh = sorted(set(a[sn]) & set(b[sn]))
        out[sn] = (round(stt.mean(a[sn][x] for x in sh), 2), round(stt.mean(b[sn][x] for x in sh), 2), len(sh)) if sh else None
    if out['N'] and out['N-']:
        m = out['N'][0] / 3 + 2 * out['N-'][0] / 3; r = out['N'][1] / 3 + 2 * out['N-'][1] / 3
        out['mix'] = (round(m, 2), round(r, 2), round(m / r, 2) if r else None)
    return out


def one(tag):'''
assert s.count(a)==1; s=s.replace(a,b,1)
a="""        vt = row(pools_of(one(VET[k]), pol), pol, k, 30 + RANK[k]) if k in VET else st_
"""
b="""        vt = row(pools_of(one(VET[k]), pol), pol, k, 30 + RANK[k]) if k in VET else st_
        if k in VET: vt['paired'] = paired(seeds_of(one(VET[k]), pol), seeds_of(START[k], pol))
"""
assert s.count(a)==1; s=s.replace(a,b)
a="""            J['t2'][pol][f'{k}_{nb}'] = row(o, pol, k, 30)
"""
b="""            J['t2'][pol][f'{k}_{nb}'] = row(o, pol, k, 30)
            if nb: J['t2'][pol][f'{k}_{nb}']['paired'] = paired(seeds_of(one(f'bug{nb}t{k}'), pol), seeds_of(START[k], pol))
"""
assert s.count(a)==1; s=s.replace(a,b)
# hp needed on the fixed path (no route chooser)
a='''    for hp in range(30, 61):
        nr.MAXHP = hp; s = R.summ(R.runs(None, pol, 'third', 600, tier=tier, pools=o))['survive']; nr.MAXHP = 30
        if s >= target: return hp'''
b='''    for hp in range(30, 61):
        if fixed_surv(o, hp, 1000) >= target: return hp'''
assert s.count(a)==1; s=s.replace(a,b)
a="def hp_needed("
b='''def fixed_surv(o, hp, n):
    """the old census path (N, N, E, N, REST, Rack; 1 in 3 Routers with the Adjuster): no route choice, so a build cannot buy extra fights"""
    nr.MAXHP = hp; out = []
    for sd in range(1, n + 1):
        rr = random.Random(sd * 31 + 5); nn_ = lambda: 'N' if rr.random() < 1 / 3 else 'N-'
        out.append(nr.compose_fixed([nn_(), nn_(), 'E', nn_(), 'H', 'R'], hp, lambda sn: rr.choice(o[sn])))
    nr.MAXHP = 30; return round(100 * sum(r['survived'] for r in out) / n, 1)


def hp_needed('''
assert s.count(a)==1; s=s.replace(a,b)
a='''    if d['run']:          # the old census path (N, N, E, N, REST, Rack; 1 in 3 Routers with the Adjuster): no route choice, so the build cannot buy extra fights
        nr.MAXHP = hp; out = []
        for sd in range(1, N + 1):
            rr = random.Random(sd * 31 + 5); nn_ = lambda: 'N' if rr.random() < 1 / 3 else 'N-'
            out.append(nr.compose_fixed([nn_(), nn_(), 'E', nn_(), 'H', 'R'], hp, lambda sn: rr.choice(o[sn])))
        nr.MAXHP = 30; d['run']['fixed'] = round(100 * sum(r['survived'] for r in out) / N, 1)
'''
b='''    if d['run']: d['run']['fixed'] = fixed_surv(o, hp, N)
'''
assert s.count(a)==1; s=s.replace(a,b)
a="""    t1s = J['t1'][pol]['1']['start']['run']
    if t1s:"""
b="""    t1s = J['t1'][pol]['1']['start']['run']
    if t1s: t1s = dict(survive=t1s['fixed'])
    if t1s:"""
assert s.count(a)==1; s=s.replace(a,b)
open(p,'w').write(s)
p='D:/rc_tmp/combat_concepts/D4_B1/b1_tables.py'; s=open(p).read()
s=s.replace("'| policy | tier | build | normal fight | step (this tier / previous, same build line) | vet / start | Router",
            "'| policy | tier | build | normal fight | step (this tier / previous, same build line) | vet / start (same seeds: vet / start, n N, N-) | Router")
s=s.replace("""            vs = round(r['mix'] / T[k]['start']['mix'], 2) if b == 'vet' and r['mix'] and T[k]['start']['mix'] else '-'""",
"""            vs = round(r['mix'] / T[k]['start']['mix'], 2) if b == 'vet' and r['mix'] and T[k]['start']['mix'] else '-'
            pp = r.get('paired') or {}
            if b == 'vet' and pp.get('mix'): vs = f"{vs} ({pp['mix'][0]} / {pp['mix'][1]} = x{pp['mix'][2]}, n {pp['N'][2]}, {pp['N-'][2]})\"""")
s=s.replace("'| policy | tier | Bugs | normal fight | x 0 Bugs |", "'| policy | tier | Bugs | normal fight | x 0 Bugs (same seeds: Bugs / 0, x, n N, N-; Elite, Rack same seeds) |")
s=s.replace("""            x = round(r['mix'] / b0, 2) if r['mix'] and b0 else '-'""",
"""            x = round(r['mix'] / b0, 2) if r['mix'] and b0 else '-'
            pp = r.get('paired') or {}
            if pp.get('mix'): x = f"{x} ({pp['mix'][0]} / {pp['mix'][1]}, x{pp['mix'][2]}, n {pp['N'][2]}, {pp['N-'][2]}; E {pp['E'][0] if pp['E'] else '-'} / {pp['E'][1] if pp['E'] else '-'}, R {pp['R'][0] if pp['R'] else '-'} / {pp['R'][1] if pp['R'] else '-'})\"""")
s=s.replace("Run HP a build would need for T1 survival (smallest run HP whose generated-map survival reaches the starting deck\'s T1 survival; 600 netruns per step):",
            "Run HP a build would need for T1 survival on the fixed path (smallest run HP whose fixed-path survival reaches the starting deck\'s T1 fixed-path survival; 1000 netruns per step):")
open(p,'w').write(s); print('ok', 'fixed-path survival reaches' in s)
