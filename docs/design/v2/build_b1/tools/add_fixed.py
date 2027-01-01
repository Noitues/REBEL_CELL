p='D:/rc_tmp/combat_concepts/D4_B1/b1_report.py'; s=open(p).read()
a="""    d['run'] = survival(o, pol, tier, hp)
"""
b="""    d['run'] = survival(o, pol, tier, hp)
    if d['run']:          # the old census path (N, N, E, N, REST, Rack; 1 in 3 Routers with the Adjuster): no route choice, so the build cannot buy extra fights
        nr.MAXHP = hp; out = []
        for sd in range(1, N + 1):
            rr = random.Random(sd * 31 + 5); nn_ = lambda: 'N' if rr.random() < 1 / 3 else 'N-'
            out.append(nr.compose_fixed([nn_(), nn_(), 'E', nn_(), 'H', 'R'], hp, lambda sn: rr.choice(o[sn])))
        nr.MAXHP = 30; d['run']['fixed'] = round(100 * sum(r['survived'] for r in out) / N, 1)
"""
assert a in s; s=s.replace(a,b); open(p,'w').write(s)
p='D:/rc_tmp/combat_concepts/D4_B1/b1_tables.py'; s=open(p).read()
s=s.replace("""def surv(r): return '-' if not r.get('run') else f"{r['run']['survive']} % ({r['run']['ci'][0]}-{r['run']['ci'][1]})\"""",
 """def surv(r): return '-' if not r.get('run') else f"{r['run']['survive']} % ({r['run']['ci'][0]}-{r['run']['ci'][1]}); fixed path {r['run']['fixed']} %\"""")
open(p,'w').write(s); print('fixed' in s)
