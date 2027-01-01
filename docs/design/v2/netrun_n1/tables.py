"""census.md from census.json + fights.jsonl: python tables.py"""
import sys, json
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1')
import netrun2 as nr
J = json.load(open(nr.HERE + '/census.json'))
P = nr.Pools()
NAME = dict(look='lookahead-2 (good)', greedy='greedy (okay)', novice='novice (bad)')
POLS = ['look', 'greedy', 'novice']
L = []
w = L.append
pct = lambda x: f'{x} %' if x is not None else '-'


def kinds(d, gen=True):
    if gen: return f"Router {d.get('R', 0)}, Elite {d.get('E', 0)}, L4 Rack {d.get('K', 0)}, final Rack {d.get('F', 0)}"
    return f"Router {d.get('N', 0) + d.get('N-', 0)}, Elite {d.get('E', 0)}, Rack {d.get('R', 0)}"


w('# D4-N1 netrun census on generated maps (game-v2, Shifting Waves E11 combat)')
w('')
w('How the numbers are made (README.md has the detail): every fight is played once by its combat policy (fights.py, hp 999 so nobody dies mid-fight) into a pool;')
w('a netrun walks a generated map (netrun2.gen_map, the shipped generator shape) and draws each fight from the pool of its kind; run HP 30 carries over and a fight whose')
w('loss reaches the HP left kills the operative. The combat policies never read run HP, so this equals the carried run (tools/validate.py: 80 fights replayed at 4-8 HP,')
w('0 mismatches). Netruns per row: 1000 generated maps (maps 1-1000, the same maps for every row); the CI is the 5-95 % range over 20-30 pool bootstraps x 300 netruns.')
w(f"Pool fights read: {sum(len(v) for v in P.d.values())} ({P.bad} line(s) lost to a concurrent append).")
w('')
w('## Fight pools (tier 1, HP lost per fight; N = Router, E = Elite lineup (also the layer-4 Rack), R = Rack lineup; "-" = no Adjuster)')
w('| policy | N | N- | E | E- | R | R- |')
w('|---|---|---|---|---|---|---|')
for p in POLS:
    ps = J['pools_base'][p]
    w(f"| {NAME[p]} | " + ' | '.join(f"{ps[s]['lost']} = {ps[s]['pct']} % (n {ps[s]['n']}, 0 HP {ps[s]['zero']} %)" if s in ps else '-' for s in ('N', 'N-', 'E', 'E-', 'R', 'R-')) + ' |')
w('')
w('## Task 1 (C7): generated map paths vs the old census path (Adjuster in every fight, E11)')
w('Old path = Router, Router, Elite, Router, REST (9), Server Rack. Generated = 7 layers; the route chooser plans per policy (README). "HP at the final Rack" = HP on')
w('arrival at the final Rack (runs that reach it). Deaths count where the run ended.')
w('| policy | path | survival | CI | fights per run | took the L4 Rack | reached the final Rack | HP at the final Rack | HP left (survivors) | deaths by node |')
w('|---|---|---|---|---|---|---|---|---|---|')
for p in POLS:
    t = J['t1'][p]
    for key, nm, gen in (('old', 'old census path', False), ('gen', 'generated map', True)):
        s = t[key]
        w(f"| {NAME[p]} | {nm} | {s['survive']} % | {tuple(t['ci']) if key == 'gen' else '-'} | {s['fights']} | {pct(s['rack4']) if gen else '-'} | {s['reach_final']} % | {s['hp_final_in']} | {s['hp_end']} | {kinds(s['died_at'], gen)} |")
w('')
w('Same, with the recommended Adjuster regime (task 3: Elite and Racks always, 1 in 3 Routers):')
w('| policy | path | survival | fights per run | took the L4 Rack | HP at the final Rack | HP left (survivors) | deaths by node |')
w('|---|---|---|---|---|---|---|---|')
for p in POLS:
    t = J['t1'][p]
    for key, nm, gen in (('old_third', 'old census path', False), ('gen_third', 'generated map', True)):
        s = t[key]
        w(f"| {NAME[p]} | {nm} | {s['survive']} % | {s['fights']} | {pct(s['rack4']) if gen else '-'} | {s['hp_final_in']} | {s['hp_end']} | {kinds(s['died_at'], gen)} |")
w('')
w('## Task 2 (change 1): JACK OUT after the layer-4 Rack when HP < X (Adjuster regime: third)')
w('Survival = not dead (an extraction survives). Clear = reached and won the final Rack. Netruns per cell: 1000; CI over 20 bootstraps x 300.')
w('| policy | X | survival | CI | extracted | cleared | reached the final Rack | took the L4 Rack | fights per run |')
w('|---|---|---|---|---|---|---|---|---|')
for p in POLS:
    for x in ('None', '6', '9', '12', '15', '18'):
        s = J['t2'][p][x]
        w(f"| {NAME[p]} | {'never' if x == 'None' else x} | {s['survive']} % | {tuple(s['ci']) if 'ci' in s else '-'} | {s['extract']} % | {s['clear']} % | {s['reach_final']} % | {s['rack4']} % | {s['fights']} |")
w('')
w('Push-your-luck read: runs that captured the layer-4 Rack and pushed on (no extraction), by HP right after the capture (4000 netruns per policy):')
w('| policy | ' + ' | '.join(J['t2']['greedy']['bands']) + ' |')
w('|---|' + '---|' * len(J['t2']['greedy']['bands']))
for p in POLS:
    b = J['t2'][p]['bands']
    w(f"| {NAME[p]} | " + ' | '.join(f"die {v['died']} % (n {v['n']}, {v['fights_left']} fights left)" if v['n'] else '-' for v in b.values()) + ' |')
w('')
w('## Task 3 (C2): Adjuster frequency')
w('Normal fight = mean HP lost per Router as % of run HP 30 (bands: good 4-10, okay 8-15, novice 12-25). Survival on generated maps (1000 netruns; CI) and on the old path.')
w('| policy | regime | normal fight | band | survival (generated) | CI | survival (old path) | fights per run | HP at the final Rack |')
w('|---|---|---|---|---|---|---|---|---|')
band = dict(look=(4, 10), greedy=(8, 15), novice=(12, 25))
rn = dict(all='every fight (E11)', big='Elite and Racks only', third='Elite, Racks + 1 in 3 Routers')
for p in POLS:
    for reg in ('all', 'big', 'third'):
        s = J['t3'][p][reg]; lo, hi = band[p]
        w(f"| {NAME[p]} | {rn[reg]} | {s['normal_pct']} % | {lo}-{hi} {'ok' if lo <= s['normal_pct'] <= hi else 'MISS'} | {s['survive']} % | {tuple(s['ci'])} | {s['fixed']['survive']} % | {s['fights']} | {s['hp_final_in']} |")
w('')
if 't4' in J:
    w('## Task 4 (change 3): per-tier combat table (E_TIER; Adjuster regime third; starting deck at every tier)')
    w('Normal fight = 1/3 x N + 2/3 x N- (pool means). Step = this tier / the tier before (target 1.20-1.30). Survival: 1000 generated netruns at that tier (maps of that tier).')
    w('| tier | levers | policy | normal fight (pips, % of 30) | step | Router with / without Adjuster (n) | Elite (n) | Rack (n) | survival | fights per run | HP at the final Rack |')
    w('|---|---|---|---|---|---|---|---|---|---|---|')
    prev = {}
    for k in ('1', '2', '3', '4'):
        t = J['t4'][k]
        for p in POLS:
            d = t[p]; mix = d['mix']; st = round(mix / prev[p], 2) if mix and prev.get(p) else '-'
            if mix: prev[p] = mix
            run = d.get('run')
            w(f"| T{k} | {t['levers'] if p == 'look' else ''} | {NAME[p]} | {mix if mix else '-'} ({d['mix_pct'] if mix else '-'} %) | {st} | {d['N']} / {d['Nm']} ({d['n'][0]} / {d['n'][1]}) | {d['E']} ({d['nE']}) | {d['R']} ({d['nR']}) | "
              f"{str(run['survive']) + ' %' if run else 'not measured'} | {run['fights'] if run else '-'} | {run['hp_final_in'] if run else '-'} |")
    w('')
if 't5' in J:
    w('## Task 5 (C8): Heat 50 / ICE 7 lever (T1, base = the third regime; target greedy x1.15 per normal fight)')
    w('| policy | base normal fight | candidate | normal fight | x base | survival (generated, base -> lever) |')
    w('|---|---|---|---|---|---|')
    for p in POLS:
        o = J['t5'][p]
        w(f"| {NAME[p]} | {o['base']} | Adjuster in every Router | {o['adj_all']['lost']} | {o['adj_all']['x']} | {o['adj_all']['run_base']} % -> {o['adj_all']['run']} % |")
        w(f"| {NAME[p]} | {o['base']} | Adjuster in 2 of 3 Routers | {o['adj_two_thirds']['lost']} | {o['adj_two_thirds']['x']} | - |")
        for tag in ('c3w5', 'wu3', 'cw5', 'pkt3', 'st2'):
            if tag in o:
                c = o[tag]
                if 'lost' in c: w(f"| {NAME[p]} | {o['base']} | {c['name']} (n {c['n'][0]} / {c['n'][1]}) | {c['lost']} | {c['x']} | - |")
                else: w(f"| {NAME[p]} | - | {c['name']} (no-Adjuster Routers only, n {c['n'][1]}) | {c['lost_nm']} | {c['x_nm']} (vs N-) | - |")
    w('')
if 't5' in J:
    w('Recommended lever (Adjuster in 2 of 3 Routers instead of 1 of 3) at every tier (the tier pools of task 4; survival: 1000 generated netruns):')
    w('| policy | tier | normal fight, base | with Heat 50 | x base | survival base -> Heat 50 |')
    w('|---|---|---|---|---|---|')
    for p in POLS:
        for k, r in J['t5'][p].get('two_by_tier', {}).items():
            w(f"| {NAME[p]} | T{k} | {r['base']} | {r['two']} | {r['x']} | {str(r['run_base']) + ' % -> ' + str(r['run_two']) + ' %' if 'run_base' in r else 'not measured'} |")
    w('')
open(nr.HERE + '/census.md', 'w', encoding='utf-8').write('\n'.join(L) + '\n')
print('\n'.join(L))
