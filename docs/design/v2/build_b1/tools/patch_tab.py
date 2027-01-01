p = 'D:/rc_tmp/combat_concepts/D4_N1/tables.py'
s = open(p, encoding='utf-8').read()
a = """open(nr.HERE + '/census.md', 'w'"""
b = """if 't5' in J:
    w('Recommended lever (Adjuster in 2 of 3 Routers instead of 1 of 3) at every tier (the tier pools of task 4; survival: 1000 generated netruns):')
    w('| policy | tier | normal fight, base | with Heat 50 | x base | survival base -> Heat 50 |')
    w('|---|---|---|---|---|---|')
    for p in POLS:
        for k, r in J['t5'][p].get('two_by_tier', {}).items():
            w(f"| {NAME[p]} | T{k} | {r['base']} | {r['two']} | {r['x']} | {str(r['run_base']) + ' % -> ' + str(r['run_two']) + ' %' if 'run_base' in r else 'not measured'} |")
    w('')
open(nr.HERE + '/census.md', 'w'"""
assert s.count(a) == 1; s = s.replace(a, b); open(p, 'w', encoding='utf-8').write(s); print('ok')
