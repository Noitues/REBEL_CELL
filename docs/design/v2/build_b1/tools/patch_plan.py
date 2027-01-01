p = 'D:/rc_tmp/combat_concepts/D4_N1/netrun2.py'
s = open(p, encoding='utf-8').read()
a = """            h = hp; rw = 0.0; ext = False
            for q in p:
                k = node_of(L, q)['kind']; rw += REWARD[k]
                if k == 'H': h = min(MAXHP, h + REST_HEAL)
                if k in FIGHT: h -= mu[k]
                if k == 'K' and extract_x is not None and h < extract_x:
                    ext = True; break
            ok = h >= SAFETY or ext"""
b = """            h = hp; rw = 0.0; ext = False; h_f = None
            for q in p:
                k = node_of(L, q)['kind']; rw += REWARD[k]
                if k == 'H': h = min(MAXHP, h + REST_HEAL)
                if k == 'F': h_f = h
                if k in FIGHT: h -= mu[k]
                if k == 'K' and extract_x is not None and h < extract_x:
                    ext = True; break
            # risk-aware: arrive at the final Rack (expected HP) above its 80th-percentile loss (mu['Fq']), else plain SAFETY on the end HP
            ok = ext or (h_f >= mu['Fq'] + 1 if 'Fq' in mu and h_f is not None else h >= SAFETY)"""
assert s.count(a) == 1; s = s.replace(a, b); open(p, 'w', encoding='utf-8').write(s)
p = 'D:/rc_tmp/combat_concepts/D4_N1/report.py'
s = open(p, encoding='utf-8').read()
a = """    chooser = 'novice' if pol == 'novice' else 'plan'"""
b = """    if RISK:
        fq = sorted(pools['R' if regime != 'none' else 'R-']); mu['Fq'] = fq[int(0.8 * (len(fq) - 1))]
    chooser = 'novice' if pol == 'novice' else 'plan'"""
assert s.count(a) == 1; s = s.replace(a, b)
a = """NAME = dict("""
b = """import os
RISK = os.environ.get('N1_PLAN', 'risk') == 'risk'      # planner: 'risk' (arrive at the final Rack above its 80th-percentile loss) | 'mean' (SAFETY on the expected end HP)
NAME = dict("""
assert s.count(a) == 1; s = s.replace(a, b); open(p, 'w', encoding='utf-8').write(s); print('ok')
