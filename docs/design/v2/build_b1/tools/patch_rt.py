p = 'D:/rc_tmp/combat_concepts/D4_N1/report_tiers.py'
s = open(p, encoding='utf-8').read()
a = s[s.index("TIERS = {"):s.index("def normal(o):")]
b = '''TIERS = {1: dict(N=['base'], E=['base'], R=['base']), 2: dict(N=['c3w6'], E=['base'], R=['base']),
         3: dict(N=['c3w6wu3'], E=['c3w6wu3'], R=['c3w6wu3']), 4: dict(N=['T4', 'c3w6wu3w6'], E=['T4'], R=['T4'])}
LEVERS = {1: 'E11: normal climax 2 units / width 4 / no Ring; waves of 2 units / width 4; 4 waves',
          2: 'normal climax 3 units / width 6, no Ring (E_NODEN=0,0,10,3,6,0); Elite / Rack as T1',
          3: 'T2 + waves of 3 units / width 5 on every node (E_WU=3 E_WMAX=5)',
          4: 'T2 + waves of 3 units / full ring on every node (E_WU=3 E_WMAX=6)'}


def tier_pools(k, pol):
    """pool per sim node, merged over the tags listed (same knobs; a seed played twice gives the same fight)"""
    t = TIERS[k]; o = {}
    for sn, key in (('N', 'N'), ('N-', 'N'), ('E', 'E'), ('R', 'R')):
        d = {}
        for tag in t[key]: d.update(R.P.d.get((tag, pol, sn), {}))
        if d: o[sn] = [v for _, v in sorted(d.items())]
    return o


'''
s = s.replace(a, b)
a = """        J['t5'][pol] = out"""
b = """        out['two_by_tier'] = {}
        for k in (1, 2, 3, 4):
            o = tier_pools(k, pol)
            if 'N' in o and 'N-' in o:
                nb = normal(o)['mix']; n2 = 2 * stt.mean(o['N']) / 3 + stt.mean(o['N-']) / 3
                row = dict(base=nb, two=round(n2, 2), x=round(n2 / nb, 3))
                if all(x in o for x in ('E', 'R')):
                    row['run_base'] = R.summ(R.runs(None, pol, 'third', N, tier=k, pools=o))['survive']; row['run_two'] = R.summ(R.runs(None, pol, 'two', N, tier=k, pools=o))['survive']
                out['two_by_tier'][str(k)] = row
        J['t5'][pol] = out"""
assert s.count(a) == 1; s = s.replace(a, b); open(p, 'w', encoding='utf-8').write(s); print('ok')
