"""B1 selftest: python tools/selftest_b1.py  (env E_* = the hook set under test; run once per hook set, see run_selftest.sh)
1. preview == resolve (+ log accounting) on every END TURN option over random legal play, 30 seeds x N / N- / E / R (sim.preview vs sim.end_turn).
2. seeded replay: the same fight seed + policy gives the same fight twice (greedy, 2 seeds x N / R).
3. hook effects are live: a 'shot' chip fires +FW_SHOT; a 'block' chip blocks +FW_BLOCK; FREE SOAK leaves the soaking slice's HP; a Bug never reaches
   hand or discard, drains RAM, and is drawn at most once per copy per fight.
4. hooks off (no E_FW / E_FREESOAK / E_BUG): greedy fights equal the N1 pool (fights_n1.jsonl tag 'base') seed for seed."""
import sys, os, random, json
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_B1')
import sim, fast
ok = True; msgs = []; npv = 0; nfw = nblk = nfree = nbug = 0
for node in ('N', 'N-', 'E', 'R'):
    for seed in range(1, 31):
        st = sim.new(seed, None, node); rng = random.Random(seed); rr = random.Random(seed + 77)
        for _ in range(sim.TURN_CAP):
            r0 = sim.turn_ram(st['turn']); b0 = st['use']['bugs']; sim.start_turn(st, rng)
            if 'Bug' in st['hand'] or 'Bug' in st['discard']: ok = False; msgs.append('bug in hand/discard')
            db = st['use']['bugs'] - b0; nbug += db
            if st['ram'] != max(0, r0 - db * sim.BUG_DRAIN): ok = False; msgs.append(f'bug drain {st["ram"]} {r0} {db}')
            for _ in range(rr.randrange(0, 4)):
                acts = sim.actions(st)
                if not acts: break
                sim.apply(st, rr.choice(acts))
            for o in sim.end_options(st):
                s2 = sim.clone(st); pv = sim.preview(s2, o); pre = sim.clone(s2); sim.end_turn(s2, o)
                if (pv['dealt'], pv['taken'], pv['kills'], pv['hp'], pv['log'], pv['wheel'], pv['ahp']) != (s2['dealt'], s2['taken'], s2['kills'], s2['hp'], s2['elog'], tuple((w['hp'], w['jam']) for w in s2['wheel']), sim.adj_hp(s2)) \
                        or not sim.log_accounts(pre, s2, s2['elog']) or sim.key(pv['after']) != sim.key(s2):
                    ok = False; msgs.append(f'preview {node} {seed} {o}')
                npv += 1
                # hook effects on this resolve
                nfree += s2['use']['free_soak'] - pre['use']['free_soak']
                fires = {}
                for e in s2['elog']:
                    if e[0] == 'fire': fires[e[1]] = fires.get(e[1], 0) + 1
                for sct, n in fires.items():
                    sl = pre['wheel'][sim.slice_at(pre, sct)]
                    want = sim.SL[sl['t']]['shots'] + (sim.FW_SHOT if sl.get('fw') == 'shot' else 0)
                    if not sim.adj_down(s2) and n != want * (2 if sim.slice_at(pre, sct) in pre['oc'] else 1): ok = False; msgs.append(f'shots {sl} {n}')
                    if sl.get('fw') == 'shot': nfw += 1
                seen = set()
                for e in s2['elog']:
                    if e[0] == 'hit' and not e[16]:
                        i_ = sim.slice_at(pre, e[3]); first = i_ not in seen; seen.add(i_)
                        sl = pre['wheel'][i_]
                        if first and sl.get('fw') == 'block' and e[10] > 0 and sl['jam'] == 0 and e[4] - e[5] > 0:
                            base = sim.SHIELD_BLOCK if sim.SL[sl['t']]['role'] == 'shield' else 1
                            if e[6] != min(e[4] - e[5], base + sim.FW_BLOCK) and not sim.SHIELD_WHOLE: ok = False; msgs.append(f'block {e}')
                            nblk += 1
            fs0 = st.get('fsoak', 0)
            opts = sim.end_options(st); o = opts[-1]
            pre = sim.clone(st); sim.end_turn(st, o); st['hp'] = 999
            soaked = [e for e in st['elog'] if e[0] == 'hit' and e[15] > 0]
            one_landing = len(soaked) == 1 and sum(1 for x in st['elog'] if x[0] == 'hit' and x[3] == soaked[0][3]) == 1
            if one_landing and fs0 > 0:      # the same END TURN without the Daemon: the soaking slice ends exactly 'soak' pips lower, nothing else moves
                e = soaked[0]; p2 = sim.clone(pre); p2['fsoak'] = 0; sim.end_turn(p2, o)
                d = [a_['hp'] - b_['hp'] for a_, b_ in zip(st['wheel'], p2['wheel'])]
                e2 = next(x for x in p2['elog'] if x[0] == 'hit' and x[14] == e[14] and x[1] == e[1])
                want = e[15] - (e[8] - e2[8])          # the soaked pips stay on the slice, less any Worm wear they now absorb
                if d[sim.slice_at(pre, e[3])] != want or sum(d) != want or p2['taken'] != st['taken']:
                    ok = False; msgs.append(f'free soak {e} {d}')
                if st['fsoak'] != max(0, fs0 - len(soaked)): ok = False; msgs.append('free soak count')
            if sim.status(st): break
        if st['use']['bugs'] > sim.NBUG: ok = False; msgs.append('bug drawn twice')
nrep = 0
for node in ('N', 'R'):
    for seed in (2, 5):
        a = fast.play_fight(('E', seed, 'greedy', 0, 999, node)); b = fast.play_fight(('E', seed, 'greedy', 0, 999, node)); nrep += 1
        if (a['lost'], a['nturns'], a['turns']) != (b['lost'], b['nturns'], b['turns']): ok = False; msgs.append(f'replay {node} {seed}')
neq = 0
hooks_on = bool(sim.FW_CHIPS or sim.FREESOAK or sim.NBUG)
if not hooks_on and sim.TIER == 1:
    ref = {}
    for l in open('D:/rc_tmp/combat_concepts/D4_B1/fights_n1.jsonl'):
        try: x = json.loads(l)
        except ValueError: continue
        if x['tag'] == 'base' and x['policy'] == 'greedy': ref[(x['node'], x['seed'])] = x['lost']
    for node in ('N', 'N-', 'E', 'R'):
        for seed in (1, 2, 3):
            f = fast.play_fight(('E', seed, 'greedy', 0, 999, node)); neq += 1
            if ref.get((node, seed)) != f['lost']: ok = False; msgs.append(f'hooks off != N1 pool {node} {seed}: {f["lost"]} vs {ref.get((node, seed))}')
env = {k: v for k, v in os.environ.items() if k.startswith('E_')}
print(f"B1 selftest {env}: {'PASS' if ok else 'FAIL'}; preview==resolve {npv} END TURN options; replays {nrep}; hooks-off == N1 pool {neq}; "
      f"live: shot-chip slice fires {nfw}, block-chip landings {nblk}, free soaks {nfree}, Bugs drawn {nbug}", msgs[:6], flush=True)
