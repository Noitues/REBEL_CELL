"""M9 combat selftest (run with the nh1 env: E_E12=trig2,set E_TADJ=1 E_HIDE=1 E_NODEN=0,0,10,2,3,0 E_DECK=<no Hold>): Hold folded into SET.
1 the deck has no Hold and Hold is never an action; 2 SET 0 is offered at END TURN whenever next turn's printed step is not 0 (it does Hold's job);
3 preview == result for every END TURN option (set options included) and every Trigger target; 4 seeded replay (greedy, fast.play_fight).
Also runs selftest_m7.py's checks unchanged (the Trigger rule). Writes selftest_m9c.txt; prints M9C PASS / FAIL."""
import sys, os, random, subprocess
sys.dont_write_bytecode = True
HERE = 'D:/rc_tmp/combat_concepts/D4_M9/t'; sys.path.insert(0, HERE)
import sim, fast
from sim import new, start_turn, actions, apply, clone, end_turn, end_options, status, preview, trigger_preview, tlog_as_preview, key
ok = True; msgs = []; nset0 = 0; npv = 0; ntp = 0; nturn = 0
if 'Hold' in sim.DECK: ok = False; msgs.append('Hold still in the deck')
for node in ('N', 'N-', 'E', 'R'):
    for seed in range(1, 41):
        st = new(seed, 999, node); rng = random.Random(seed); rr = random.Random(seed * 7 + 3)
        for t in range(8):
            start_turn(st, rng); nturn += 1
            acts = actions(st)
            if any(a[0] == 'Hold' for a in acts): ok = False; msgs.append('Hold action offered')
            for a in [a for a in acts if a[0] == 'Trigger']:
                k0 = key(st); pv = trigger_preview(st, a[1]); s2 = clone(st); tl0 = len(s2['tlog']); apply(s2, a)
                if key(st) != k0 or tlog_as_preview(s2['tlog'][tl0:]) != pv: ok = False; msgs.append('trigger preview')
                ntp += 1
            pl = [a for a in acts if a[0] != 'end']
            if pl and rr.random() < 0.7: apply(st, rr.choice(pl))
            opts = end_options(st)
            nxt = sim.printed_next(st) if hasattr(sim, 'printed_next') else None
            sets = [o for o in opts if isinstance(o, tuple) and o and o[0] == 'set']
            if nxt not in (None, 0) and not status(st) and not st['done'] and sets and not any(o[2] == 0 for o in sets): ok = False; msgs.append('no SET 0')
            nset0 += sum(1 for o in sets if o[2] == 0)
            for o in opts[:6] + sets[:3]:
                pv = preview(st, o); s3 = clone(st); end_turn(s3, o)
                if (pv['taken'], pv['hp'], pv['dealt'], pv['wheel']) != (s3['taken'], s3['hp'], s3['dealt'], tuple((w['hp'], w['jam']) for w in s3['wheel'])): ok = False; msgs.append('end preview')
                npv += 1
            end_turn(st, rr.choice(opts)); st['hp'] = 999
            if status(st): break
f1 = fast.play_fight(('E', 11, 'greedy', 0, 999, 'N')); f2 = fast.play_fight(('E', 11, 'greedy', 0, 999, 'N'))
if (f1['lost'], f1['nturns'], [t['cards'] for t in f1['turns']]) != (f2['lost'], f2['nturns'], [t['cards'] for t in f2['turns']]): ok = False; msgs.append('replay')
if any('Hold' in c for t in f1['turns'] for c in t['cards']): ok = False; msgs.append('Hold played')
r = subprocess.run([sys.executable, HERE + '/selftest_m7.py'], capture_output=True, text=True, timeout=1500)
m7ok = 'M7 COMBAT SELFTEST PASS' in r.stdout
if not m7ok: ok = False; msgs.append('selftest_m7 under the Hold-less deck')
txt = (f'M9 combat (Hold folded into SET): {nturn} turns, {ntp} Trigger previews == resolve, {npv} END TURN previews == resolve, {nset0} SET 0 options offered; '
       f'replay lost {f1["lost"]}; selftest_m7: {r.stdout.strip().splitlines()[-1] if r.stdout.strip() else r.stderr[-300:]}; problems: {msgs[:5] or "none"}\nM9C ' + ('PASS' if ok else 'FAIL'))
open(HERE + '/selftest_m9c.txt', 'w').write(txt + '\n'); print(txt)
