"""M7 task 4: the floor and the fast path. Every policy (route mode careful / plan / hungry, claim plan 3/3/1 = the shortest (the 3 Exploit chains + 1 T3) or 4/3/2,
stationing on / off) under all M7 rules; the fastest winning campaign, wins under 8 runs (must be none), and the Heat by run on the fastest paths.
python speed.py BP_JSON N -> speed.json"""
import sys, json, copy, statistics as stt, multiprocessing as mp
sys.dont_write_bytecode = True
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_M7')


def job(a):
    import campaign as CP, h, m7run
    name, plan, mode, station, bp, n, lever_extra = a
    CP.CFG.update({'PLAN': tuple(plan), 'RACK_SCH': {int(k): v for k, v in m7run.BASE_CFG['RACK_SCH'].items()}, 'COOL_AMT': 10, 'CYC_KEEP': 0.5})
    lev = dict(m7run.M5, fall='F2', clean_rule='le2', home_noinf=True, rank_top=True, rank_sockets=True, pick='mix', station=station); lev.update(lever_extra)
    bank = CP.Bank(CP.CFG['NBANK'], chip_p=1.0, kchip_p=1.0, m7=True)
    cls = h.ICamp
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
    w = [c for c in cs if c['outcome'] == 'WIN']
    runs = sorted(c['runs'] for c in w)
    mn = runs[0] if runs else None
    fast = [c for c in w if c['runs'] == mn]
    fast2 = [c for c in w if c['runs'] <= (mn or 0) + 1]
    heat = [round(stt.mean(c['heat_log'][i] for c in fast2 if len(c['heat_log']) > i), 1) for i in range(max(len(c['heat_log']) for c in fast2))] if fast2 else None
    return dict(name=name, plan=plan, mode=mode, station=station, win=round(100 * len(w) / n, 1), min=mn, n_min=len(fast), lt8=sum(1 for x in runs if x < 8),
                at8=sum(1 for x in runs if x == 8), le10=round(100 * sum(1 for x in runs if x <= 10) / n, 1), mean_win=round(stt.mean(runs), 1) if runs else None,
                med_win=runs[len(runs) // 2] if runs else None, fastest_heat=fast[0]['heat_log'] if fast else None, fastest_log=[list(x) for x in fast[0]['log']] if fast else None,
                heat_by_run_min_plus1=heat, raids_fast=round(stt.mean(c['raids'] for c in fast2), 2) if fast2 else None)


if __name__ == '__main__':
    bp = json.loads(sys.argv[1]); n = int(sys.argv[2]); jobs = []
    for mode in ('careful', 'plan', 'hungry'):
        for station in (True, False):
            jobs.append(('RUSH_%s_%s' % (mode, 'st' if station else 'nost'), (3, 3, 1), mode, station, bp, n, {'rush': True}))
    for plan in ((3, 3, 1), (4, 3, 2)):
        for mode in ('careful', 'plan', 'hungry'):
            for station in (True, False):
                jobs.append(('P%d%d%d_%s_%s' % (plan + (mode, 'st' if station else 'nost')), plan, mode, station, bp, n, {}))
    out = []
    with mp.Pool(3) as p:
        for r in p.imap_unordered(job, jobs):
            out.append(r); print(r['name'], 'win', r['win'], 'min', r['min'], 'n_min', r['n_min'], '<8', r['lt8'], '=8', r['at8'], '<=10 %', r['le10'], 'mean', r['mean_win'], 'med', r['med_win'], 'heat', r['fastest_heat'], flush=True)
    json.dump(sorted(out, key=lambda r: r['name']), open('D:/rc_tmp/combat_concepts/D4_M7/speed.json', 'w'), indent=1)
