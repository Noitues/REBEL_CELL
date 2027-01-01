"""b1.json -> b1.md (python b1_tables.py)"""
import json
J = json.load(open('D:/rc_tmp/combat_concepts/D4_B1/b1.json'))
NAME = dict(look='lookahead-2', greedy='greedy', novice='novice')
L = ['# B1 build hooks + INFECTED Bug cards (game-v2, Waves E11 + N1 tier table)', '',
     'Every number below is from B1 fight pools (fights_greedy.jsonl, fights_look.jsonl) or N1\'s starting-deck pools (fights_n1.jsonl), composed into 1000 '
     'generated netruns per cell (netrun2, Adjuster regime third, REST 9, no jack out). CI = 5-95 % over 20 pool bootstraps x 300 netruns. n = fights per pool '
     '(N / N- / E / R). Normal fight = 1/3 N + 2/3 N- (pips; % of 30).', '']
def f(x): return '-' if x is None else x
def pct(x): return '-' if x is None else f'{x} ({round(100 * x / 30, 1)} %)'
def pse(r): return '-' if r['mix'] is None else f"{r['mix']} +/- {r['se']} ({round(100 * r['mix'] / 30, 1)} %)"
def surv(r): return '-' if not r.get('run') else f"{r['run']['survive']} % ({r['run']['ci'][0]}-{r['run']['ci'][1]}); fixed path {r['run']['fixed']} %"
def nn(r): return '/'.join(str(r['n'][k]) for k in ('N', 'N-', 'E', 'R'))
L += ['## Task 1: tier table, starting deck vs typical veteran', '',
      '| policy | tier | build | normal fight | step (this tier / previous, same build line) | vet / start (same seeds: vet / start, n N, N-) | Router with / without Adj | Elite | Rack | run HP | survival (CI) | fights / run | HP at final Rack | n |',
      '|---|---|---|---|---|---|---|---|---|---|---|---|---|---|']
for pol in ('greedy', 'look', 'novice'):
    T = J['t1'][pol]; prev = {}
    for k in ('1', '2', '3', '4'):
        for b in ('start', 'vet'):
            if k == '1' and b == 'vet': continue
            r = T[k][b]; p = prev.get(b) or prev.get('start')
            step = round(r['mix'] / p, 2) if r['mix'] and p else '-'
            vs = round(r['mix'] / T[k]['start']['mix'], 2) if b == 'vet' and r['mix'] and T[k]['start']['mix'] else '-'
            pp = r.get('paired') or {}
            if b == 'vet' and pp.get('mix'): vs = f"{vs} ({pp['mix'][0]} / {pp['mix'][1]} = x{pp['mix'][2]}, n {pp['N'][2]}, {pp['N-'][2]})"
            L.append(f"| {NAME[pol]} | T{k} | {b} | {pse(r)} | {step} | {vs} | {f(r['N'])} / {f(r['Nm'])} | {f(r['E'])} | {f(r['R'])} | {r['hp']} | {surv(r)} | "
                     f"{r['run']['fights'] if r.get('run') else '-'} | {r['run']['hp_final_in'] if r.get('run') else '-'} | {nn(r)} |")
            prev[b] = r['mix']
            if k == '1': prev['vet'] = r['mix']
L += ['', 'Run HP a build would need for T1 survival on the fixed path (smallest run HP whose fixed-path survival reaches the starting deck T1 fixed-path survival; 1000 netruns per step):', '',
      '| policy | tier | starting deck | typical veteran |', '|---|---|---|---|']
for pol, d in J.get('hpneed', {}).items():
    for k, v in d.items(): L.append(f"| {NAME[pol]} | T{k} | {v['start']} | {v['vet']} |")
L += ['', '## Task 2: Bug cards (INFECTED in the combat deck; 0 RAM, drains 1 RAM when drawn, takes the draw, exhausts)', '',
      '| policy | tier | Bugs | normal fight | x 0 Bugs (same seeds: Bugs / 0, x, n N, N-; Elite, Rack same seeds) | Router with / without Adj | Elite | Rack | survival (CI) | n |', '|---|---|---|---|---|---|---|---|---|---|']
for pol in ('greedy', 'look', 'novice'):
    for k in ('1', '3'):
        b0 = J['t2'][pol].get(f'{k}_0', {}).get('mix')
        for nb in ('0', '1', '2'):
            r = J['t2'][pol].get(f'{k}_{nb}')
            if not r: continue
            x = round(r['mix'] / b0, 2) if r['mix'] and b0 else '-'
            pp = r.get('paired') or {}
            if pp.get('mix'): x = f"{x} ({pp['mix'][0]} / {pp['mix'][1]}, x{pp['mix'][2]}, n {pp['N'][2]}, {pp['N-'][2]}; E {pp['E'][0] if pp['E'] else '-'} / {pp['E'][1] if pp['E'] else '-'}, R {pp['R'][0] if pp['R'] else '-'} / {pp['R'][1] if pp['R'] else '-'})"
            L.append(f"| {NAME[pol]} | T{k} | {nb} | {pse(r)} | {x} | {f(r['N'])} / {f(r['Nm'])} | {f(r['E'])} | {f(r['R'])} | {surv(r)} | {nn(r)} |")
L += ['', '## Build-size sweep (greedy; what each part of the build is worth)', '', '| tier | build | normal fight | x starting deck | Elite | Rack | run HP | survival (CI) | n |', '|---|---|---|---|---|---|---|---|---|']
for tag, r in J.get('sweep', {}).items():
    s0 = J['t1']['greedy'][str(r['tier'])]['start']['mix']
    L.append(f"| T{r['tier']} | {r['name']} | {pse(r)} | {round(r['mix'] / s0, 2) if r['mix'] and s0 else '-'} | {f(r['E'])} | {f(r['R'])} | {r['hp']} | {surv(r)} | {nn(r)} |")
open('D:/rc_tmp/combat_concepts/D4_B1/b1.md', 'w').write('\n'.join(L) + '\n'); print('\n'.join(L))
