import json, sys
import n1b
for mode in ('safe', 'credit'):
    J = json.load(open('n1b_look_greedy_novice_%s.json' % mode))
    print('\n## planner:', mode)
    print('| policy | rule | survive | CI | clear | extracted (K / L4-5 / L6) | would-have-cleared of leavers | deaths R/E/K/F |')
    print('|---|---|---|---|---|---|---|---|')
    for pol in n1b.POLS:
        for k, s in J[pol].items():
            d = s['deaths']
            print('| %s | %s | %s | %s | %s | %s (%s / %s / %s) | %s | %d/%d/%d/%d |' % (n1b.NAME[pol], k, s['survive'], s['ci'], s['clear'], s['extract'], s['leave_K'], s['leave_L45'], s['leave_L6'], s['ghost_clear'], d['R'], d['E'], d['K'], d['F']))
