P = 'D:/rc_tmp/combat_concepts/D4_E12/sim.py'
s = open(P, encoding='utf-8').read()
def rep(a, b):
    global s
    assert s.count(a) == 1, a[:70]
    s = s.replace(a, b)
rep("""        E12 = {'twd'}; n_twd = 0
        for seed in range(1, 61):""", """        n_twd = 0; n_tw1 = 0
        for mode in ('twd', 'twl'):
          E12 = {mode}
          for seed in range(1, 41):""")
# indent the body of the twd loop by 2 extra spaces: lines between 'st = new(seed); rng = random.Random(seed)\n            for _ in range(4):' and '# tag:'
i = s.index("          for seed in range(1, 41):") + len("          for seed in range(1, 41):\n")
j = s.index("        # tag: once hit")
body = s[i:j]
body = '\n'.join(('  ' + l if l.strip() else l) for l in body.split('\n'))
body = body.replace("""                      if any(a[1][0] != 2 for a in tw): ok = False; msgs.append('twd target ring')
                      for a in tw:""", """                      if mode == 'twd' and any(a[1][0] != 2 for a in tw): ok = False; msgs.append('twd target ring')
                      for a in [t for t in tw if t[1][0] == 1]:          # twl: a Twist on ring +1 turns it at this END TURN (its last step), as in E11
                          s2 = clone(st); s2['hand'] = ['Twist']; apply(s2, a); x = a[1][1]
                          st0 = step(s2, 0); old = {u['id']: u['s'] for u in s2['rings'][1]['units']}; end_turn(s2, None); n_tw1 += 1
                          for u in s2['rings'][0]['units']:
                              if u['id'] in old and u['s'] != (old[u['id']] + st0 + x) % SECT: ok = False; msgs.append('twl ring +1 not now')
                          if s2['twp'] != 0: ok = False; msgs.append('twl ring +1 pending')
                      for a in [t for t in tw if t[1][0] == 2]:""")
s = s[:i] + body.rstrip(' ') + s[j:]
rep("""        # tag: once hit""", """        # trig2: Trigger targets ring +2 only; the combined final candidates keep preview == resolve on every END TURN option
        n_t2 = 0; n_cmb = 0
        for combo in ({'trig2', 'set'}, {'twl', 'set'}):
            E12 = set(combo)
            for seed in range(1, 31):
                st = new(seed); rng = random.Random(seed)
                for _ in range(TURN_CAP):
                    start_turn(st, rng); st['hand'] = sorted(st['hand'] + ['Trigger', 'Twist']); st['ram'] = 9
                    for a in actions(st):
                        if a[0] == 'Trigger':
                            d_ = find_unit(st, a[1])[0]; n_t2 += 'trig2' in combo
                            if 'trig2' in combo and d_ != 2: ok = False; msgs.append('trig2 target ring')
                    for _ in range(rr.randrange(0, 4)):
                        acts = actions(st)
                        if not acts: break
                        apply(st, rr.choice(acts))
                    for o in end_options(st):
                        s2 = clone(st); pv = preview(s2, o); pre = clone(s2); end_turn(s2, o); n_cmb += 1
                        if (pv['dealt'], pv['taken'], pv['hp'], pv['log']) != (s2['dealt'], s2['taken'], s2['hp'], s2['elog']) or not log_accounts(pre, s2, s2['elog']) or _skey(pv['after']) != _skey(s2):
                            ok = False; msgs.append(f'preview {sorted(combo)} seed {seed}')
                    end_turn(st, rr.choice(end_options(st))); st['hp'] = 999
                    if status(st): break
        # tag: once hit""")
rep("""retain {n_ret} turns; twd {n_twd} delayed Twists; tag""", """retain {n_ret} turns; twd / twl {n_twd} delayed ring +2 Twists land where arrival_sector said, {n_tw1} ring +1 Twists turn now; '
          f'trig2 {n_t2} Trigger targets on ring +2 only; {n_cmb} END TURN options preview==resolve under trig2+set and twl+set; tag""")
open(P, 'w', encoding='utf-8').write(s); print('ok')
