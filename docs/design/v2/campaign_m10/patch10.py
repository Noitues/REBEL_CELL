p = 'D:/rc_tmp/combat_concepts/D4_M7/speed.py'
s = open(p).read()
a = "    cs = h.campaigns(n, mode, bank, lev, {int(k): v for k, v in bp.items()})\n"
assert a in s
s = s.replace(a, """    cls = h.ICamp
    if lever_extra.get('rush'):
        ORDER = ['t1_a', 't2_intel', 't1_b', 't2_breach', 't1_c', 't2_virus', 't3_core']
        class Rush(h.ICamp):
            def next_job(s):
                # the shortest plan: the 3 Exploit chains, then one T3 Site, then the breach; anything off-plan falls back to the normal policy
                top = max([o.rank for o in s.avail()] or [-1])
                if top >= CP.CFG['BREACH_RANK'] and len(s.exploits) == 3 and any(CP.RD.TIER[x] == 3 and v in ('OK', 'DOWN') for x, v in s.city.owned.items()): return ('breach', 4, None)
                for x in ORDER:
                    if s.city.owned.get(x) in ('OK', 'DOWN'): continue
                    t = CP.RD.TIER[x]
                    if CP.claimable(s.city.owned, x) and top >= t - 1 and s.avail(): return ('netrun', t, x)
                    break
                return super().next_job()
        cls = Rush
    cs = h.campaigns(n, mode, bank, lev, {int(k): v for k, v in bp.items()}, cls)
""")
a = "    for plan in ((3, 3, 1), (4, 3, 2)):\n"
s = s.replace(a, "    for mode in ('careful', 'plan', 'hungry'):\n        for station in (True, False):\n            jobs.append(('RUSH_%s_%s' % (mode, 'st' if station else 'nost'), (3, 3, 1), mode, station, bp, n, {'rush': True}))\n" + a)
open(p, 'w').write(s); print('ok')
