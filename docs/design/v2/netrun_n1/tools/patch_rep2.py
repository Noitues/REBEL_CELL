p = 'D:/rc_tmp/combat_concepts/D4_N1/report.py'
s = open(p, encoding='utf-8').read()
a = """            R0 = runs('base', p, 'all', N, None)
            bands = {}
            for lo, hi in ((1, 6), (6, 9), (9, 12), (12, 15), (15, 18), (18, 21), (21, 31)):
                X = [r for r in R0 if r.get('hp_after_rack4') is not None and lo <= r['hp_after_rack4'] < hi]
                bands[f'{lo}-{hi - 1}'] = dict(n=len(X), clear=round(100 * sum(r['cleared'] for r in X) / len(X)) if X else None)"""
b = """            R0 = runs('base', p, REG, 4 * N, None, seed0=20001)
            bands = {}
            for lo, hi in ((1, 6), (6, 9), (9, 12), (12, 15), (15, 18), (18, 22), (22, 31)):
                X = [r for r in R0 if r.get('hp_after_rack4') is not None and lo <= r['hp_after_rack4'] < hi]
                bands[f'{lo}-{hi - 1}'] = dict(n=len(X), clear=round(100 * sum(r['cleared'] for r in X) / len(X)) if X else None,
                                               fights_left=round(sum(sum(1 for f in r['fights'] if f[0] != 'K') - sum(1 for f in r['fights'][:[x[0] for x in r['fights']].index('K')]) for r in X) / max(1, len(X)), 2))"""
assert s.count(a) == 1; s = s.replace(a, b)
s = s.replace("""                R = runs('base', p, 'all', N, x); s = summ(R)""", """                R = runs('base', p, REG, N, x); s = summ(R); s['ci'] = boot('base', p, REG, x, B=20)""")
s = s.replace("""            J['t1'][p] = dict(old=summ(fixed('base', p, N)), gen=summ(runs('base', p, 'all', N)), ci=boot('base', p, 'all'))""",
"""            J['t1'][p] = dict(old=summ(fixed('base', p, N)), gen=summ(runs('base', p, 'all', N)), ci=boot('base', p, 'all'),
                              old_third=summ(fixed('base', p, N, 'third')), gen_third=summ(runs('base', p, 'third', N)))""")
s = s.replace("""RISK = os.environ.get""", """REG = os.environ.get('N1_REG', 'third')     # Adjuster regime for tasks 2, 4, 5 (task 3's pick)
RISK = os.environ.get""")
s = s.replace("""    try: J = json.load(open(nr.HERE + '/census.json'))""", """    try: J = json.load(open(nr.HERE + '/census.json')) if what != 'all' else {}""")
open(p, 'w', encoding='utf-8').write(s); print('ok')
