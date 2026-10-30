"""M10 runner: m9run + the M10 metrics (reveals, breach share of losses, CITY LOST, raid strength, DOSEs left, Bugs per run).
python m10run.py CONFIG.json N [PROCS] -> CONFIG_out.json + lines. Config = list of {name, cfg, lever_set, modes}; every config starts from the
adopted M9 pick cfg9b R_B_rack80 (lever_set / cfg entries are applied on top; a None value removes a lever)."""
import sys, os, json, time, copy, statistics as stt, multiprocessing as mp
sys.dont_write_bytecode = True
os.environ['M8_T3'] = 'h12'
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import m9run as R9, m7run as R7

PICK = [c for c in json.load(open(os.path.join(HERE, 'cfg9b.json'))) if c['name'] == 'R_B_rack80'][0]


def analyse(cs):
    s = R9.analyse(cs); n = len(cs); R = max(1, sum(c['raids'] for c in cs))
    m = [c['m10'] for c in cs]
    s['reveals_raid'] = round(sum(x['reveals'] for x in m) / R, 3); s['rev_share'] = round(sum(x['rev_raids'] for x in m) / R, 3)
    s['rev2_share'] = round(sum(x['rev2_raids'] for x in m) / R, 3); s['stars'] = round(sum(x['stars'] for x in m) / n, 2)
    s['core_raids'] = round(sum(x['core_raids'] for x in m) / n, 3)
    nl = sum(1 for c in cs if c['outcome'] in ('BREACHED', 'CITY LOST'))
    s['breach_share'] = round(100 * sum(x['core_loss'] for x in m) / nl, 1) if nl else None
    s['elite_sch'] = round(sum(x['elite_sch'] for x in m) / n, 1); s['clean_first'] = round(sum(x['clean_first'] for x in m) / n, 2)
    g = [v for x in m for v in x['gain']]; d = [v for x in m for v in x['dmg']]
    s['gain_mean'] = round(stt.mean(g), 1) if g else None; s['dmg_mean'] = round(stt.mean(d), 1) if d else None
    s['dose_end'] = round(sum(c.get('dose_end', 0) for c in cs) / n, 2)
    s['inf_end'] = round(sum(c.get('inf_end', 0) for c in cs) / n, 2)
    s['inf3_share'] = round(100 * sum(1 for c in cs if c.get('peak_inf', 0) >= 3) / n, 1)
    return s


def work(job):
    import h, campaign as CP
    name, cfg, lever, modes, n, bp, chip_p, kchip_p, m7, capbase = job
    if not hasattr(CP, '_CFG0'): CP._CFG0 = copy.deepcopy(CP.CFG)
    CP.CFG.clear(); CP.CFG.update(copy.deepcopy(CP._CFG0))
    CP.CFG.update({k: (tuple(v) if k in ('PLAN', 'JACK', 'STAR_W', 'GAIN_CUTS') else ({int(a): b for a, b in v.items()} if k in ('RACK_SCH', 'RACK_H') else v)) for k, v in cfg.items()})
    banks = {}; out = {}
    for m in modes:
        g = m == 'good'
        if g not in banks: banks[g] = CP.Bank(CP.CFG['NBANK'], chip_p=chip_p, kchip_p=kchip_p, m7=m7, capbase=capbase, good=g)
        cs = h.campaigns(n, m, banks[g], dict(lever), {int(k): v for k, v in bp.items()})
        out[m] = analyse(cs)
    return name, out


def line(name, m, s):
    return ('%-22s %-7s loss %5.1f (B %4.1f C %4.1f) brS %s winruns %s min %s raids %4.1f hh %.2f clean %.2f D %.2f inf %.2f pk %.2f bug %.3f doseE %.2f rev %.2f/%.2f/%.2f '
            'core %.2f esch %.1f gain %s dmg %s pick %.2f/%.2f/%.2f' % (
                name, m, s['loss'], s['breached'], s['city_lost'], s['breach_share'], s['win_runs'], s['win_min'], s['raids'], s['home_hits_raid'], s['clean_rate'], s['deaths'],
                s['inf_held'], s['peak_inf'], s['bugs_run'], s['dose_end'], s['reveals_raid'], s['rev_share'], s['rev2_share'], s['core_raids'], s['elite_sch'], s['gain_mean'], s['dmg_mean'],
                s['pick_socket'], s['pick_refit'], s['pick_station']))


def jobs_of(fn, n):
    jobs = []
    for c in json.load(open(fn)):
        lev = dict(R7.M5); lev.update(PICK['lever_set'])
        for k, v in (c.get('lever_set') or {}).items():
            if v is None: lev.pop(k, None)
            else: lev[k] = v
        cfg = dict(R7.BASE_CFG); cfg.update(PICK['cfg']); cfg.update(c.get('cfg', {}))
        jobs.append((c['name'], cfg, lev, c.get('modes', ['careful', 'plan', 'hungry', 'good']), n, c.get('bp', PICK['bp']), PICK['chip_p'], PICK['kchip_p'], True, PICK['capbase']))
    return jobs


if __name__ == '__main__':
    fn = sys.argv[1]; n = int(sys.argv[2]); jobs = jobs_of(fn, n)
    res = {}; t = time.time()
    with mp.Pool(min(3, int(sys.argv[3]) if len(sys.argv) > 3 else 3)) as p:
        for name, out in p.imap_unordered(work, jobs):
            res[name] = out
            for m, s in out.items(): print(line(name, m, s), flush=True)
    json.dump(res, open(fn.replace('.json', '_out.json'), 'w'), indent=1)
    print('done %.0fs' % (time.time() - t), flush=True)
