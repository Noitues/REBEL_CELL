"""M4 experiment runner. python exp.py NAME N  (configs in CONFIGS file exp_<NAME>.json: list of {name,cfg,lever,modes})"""
import sys, json, time, multiprocessing as mp
sys.dont_write_bytecode = True

def work(job):
    import h, campaign as CP
    name, cfg, lever, modes, n, bp = job
    import copy
    if not hasattr(CP, '_CFG0'): CP._CFG0 = copy.deepcopy(CP.CFG)
    CP.CFG.clear(); CP.CFG.update(copy.deepcopy(CP._CFG0))      # every job starts from the default CFG (pool workers are reused)
    CP.CFG.update({k: (tuple(v) if k == 'PLAN' else ({int(a): b for a, b in v.items()} if k in ('RACK_SCH', 'RACK_H') else v)) for k, v in cfg.items()})
    bank = CP.Bank(CP.CFG['NBANK']); out = {}
    lev = dict(lever); lev.setdefault('home_table', h.PURGE)
    for m in modes:
        cs = h.campaigns(n, m, bank, lev, {int(k): v for k, v in bp.items()} if bp else h.BP)
        st = h.stats(cs); st['bd'] = {('%s|%s|%s' % k): v for k, v in h.breakdown(cs).items()}
        # attempts excluding reclaims for completed breach path
        ex = [sum(1 for e in c['log'][:c['first_breach']] if e[0] != 'reclaim') for c in cs if c['first_breach']]
        st['att_noreclaim'] = round(sum(ex) / len(ex), 1) if ex else None
        st['deaths'] = round(sum(c['deaths'] for c in cs) / len(cs), 2); st['jacks'] = round(sum(c['jacks'] for c in cs) / len(cs), 2)
        st['reclaims'] = round(sum(c['reclaims'] for c in cs) / len(cs), 2)
        att = sorted(c['first_breach'] for c in cs if c['first_breach']); st['med'] = att[len(att)//2] if att else None
        st['home_hits_raid'] = round(sum(c['home_hits'] for c in cs) / max(1, sum(c['raids'] for c in cs)), 3)
        out[m] = st
    return name, out

if __name__ == '__main__':
    fn = sys.argv[1]; n = int(sys.argv[2]); jobs = []
    for c in json.load(open(fn)):
        jobs.append((c['name'], c.get('cfg', {}), c.get('lever', {}), c.get('modes', ['careful', 'plan', 'hungry']), n, c.get('bp')))
    res = {}; t = time.time()
    with mp.Pool(3) as p:
        for name, out in p.imap_unordered(work, jobs):
            res[name] = out
            for m, s in out.items():
                print('%-22s %-8s loss %5.1f win %5.1f stall %5.1f att %s med %s noRc %s fast %s runs %5.1f raids %4.1f hh/raid %.2f D %.2f R %.2f' % (name, m, s['loss'], s['win'], s['stall'], s['att'], s['med'], s['att_noreclaim'], s['fast'], s['runs'], s['raids'], s['home_hits_raid'], s['deaths'], s['reclaims']), flush=True)
    json.dump(res, open(fn.replace('.json', '_out.json'), 'w'), indent=1)
    print('done %.0fs' % (time.time() - t))
