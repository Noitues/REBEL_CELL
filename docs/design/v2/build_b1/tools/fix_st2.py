p='D:/rc_tmp/combat_concepts/D4_B1/tools/selftest_b1.py'; s=open(p).read()
a="""                for e in s2['elog']:
                    if e[0] == 'hit' and not e[16]:
                        sl = pre['wheel'][sim.slice_at(pre, e[3])]
                        if sl.get('fw') == 'block' and sl['hp'] > 0 and sl['jam'] == 0 and e[4] - e[5] > 0:"""
b="""                seen = set()
                for e in s2['elog']:
                    if e[0] == 'hit' and not e[16]:
                        i_ = sim.slice_at(pre, e[3]); first = i_ not in seen; seen.add(i_)
                        sl = pre['wheel'][i_]
                        if first and sl.get('fw') == 'block' and e[10] > 0 and sl['jam'] == 0 and e[4] - e[5] > 0:"""
assert a in s; s=s.replace(a,b)
a="""            if soaked and fs0 > 0:
                e = soaked[0]
                if e[11] != e[10] - (1 if e[6] + e[15] > 0 and e[10] > 0 else 0) - e[8] and not e[16]:
                    ok = False; msgs.append(f'free soak chipped the slice {e}')
"""
b="""            if len(soaked) == 1 and fs0 > 0:      # the same END TURN without the Daemon: the soaking slice ends exactly 'soak' pips lower, nothing else moves
                e = soaked[0]; p2 = sim.clone(pre); p2['fsoak'] = 0; sim.end_turn(p2, o)
                d = [a_['hp'] - b_['hp'] for a_, b_ in zip(st['wheel'], p2['wheel'])]
                if d[sim.slice_at(pre, e[3])] != e[15] or sum(d) != e[15] or p2['hp'] != st['hp'] or p2['taken'] != st['taken']:
                    ok = False; msgs.append(f'free soak {e} {d}')
"""
assert a in s; s=s.replace(a,b); open(p,'w').write(s)
