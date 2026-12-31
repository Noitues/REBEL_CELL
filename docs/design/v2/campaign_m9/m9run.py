"""M9 runner: m7run + the 'good' mode (lookahead-2 pool factors, okay route planner) + M9 metrics. Sets M8_T3=h12 (the M8 pick).
python m9run.py CONFIG.json N [PROCS] -> CONFIG_out.json + lines. Config = list of {name, cfg, lever_set, chip_p, kchip_p, m7, bp, capbase, modes}."""
import sys, os, json, time, copy, statistics as stt, multiprocessing as mp
sys.dont_write_bytecode = True
os.environ['M8_T3'] = 'h12'
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import m7run as R7


def analyse(cs):
    s = R7.analyse(cs); n = len(cs); R = max(1, sum(c['raids'] for c in cs))
    for k in ('socket', 'refit', 'station'): s['pick_' + k] = round(sum(c['picks'][k] for c in cs) / n, 2)
    for k in ('wound_down', 'star_cards', 'dealt', 'gate_raids', 'fr_built', 'nfr', 'dose_end'): s[k] = round(sum(c.get(k, 0) for c in cs) / n, 2)
    s['gate_rate'] = round(sum(c.get('gate_raids', 0) for c in cs) / R, 3)
    w = [c for c in cs if c['outcome'] == 'WIN']
    s['held_win'] = round(stt.mean(c['owned'] for c in w), 2) if w else None
    return s


def work(job):
    import h, campaign as CP
    name, cfg, lever, modes, n, bp, chip_p, kchip_p, m7, capbase = job
    if not hasattr(CP, '_CFG0'): CP._CFG0 = copy.deepcopy(CP.CFG)
    CP.CFG.clear(); CP.CFG.update(copy.deepcopy(CP._CFG0))
    CP.CFG.update({k: (tuple(v) if k in ('PLAN', 'JACK', 'STAR_W') else ({int(a): b for a, b in v.items()} if k in ('RACK_SCH', 'RACK_H') else v)) for k, v in cfg.items()})
    banks = {}; out = {}
    for m in modes:
        g = m == 'good'
        if g not in banks: banks[g] = CP.Bank(CP.CFG['NBANK'], chip_p=chip_p, kchip_p=kchip_p, m7=m7, capbase=capbase, good=g)
        cs = h.campaigns(n, m, banks[g], dict(lever), {int(k): v for k, v in bp.items()})
        out[m] = analyse(cs)
    return name, out


def line(name, m, s):
    return ('%-24s %-7s loss %5.1f (B %4.1f C %4.1f) win %5.1f stall %3.1f winruns %s/%s min %s p10 %s raids %4.1f hh/raid %.2f clean %.2f D %.2f wnd %.2f/%.2f held %s cards %.2f dealt %.2f stc %.2f inf %.2f pk %.2f/%.2f/%.2f gate %.2f fr %.2f r3@%s' % (
        name, m, s['loss'], s['breached'], s['city_lost'], s['win'], s['stall'], s['win_runs'], s['win_med'], s['win_min'], s['win_p10'], s['raids'], s['home_hits_raid'], s['clean_rate'], s['deaths'],
        s['wounds'], s['wound_down'], s['held_end'], s['ncards'], s['dealt'], s['star_cards'], s['inf_held'], s['pick_socket'], s['pick_refit'], s['pick_station'], s['gate_rate'], s['nfr'], s['rank3_med']))


if __name__ == '__main__':
    fn = sys.argv[1]; n = int(sys.argv[2]); jobs = []
    for c in json.load(open(fn)):
        lev = dict(R7.M5)
        for k, v in (c.get('lever_set') or {}).items():
            if v is None: lev.pop(k, None)
            else: lev[k] = v
        cfg = dict(R7.BASE_CFG); cfg.update(c.get('cfg', {}))
        jobs.append((c['name'], cfg, lev, c.get('modes', ['careful', 'plan', 'hungry', 'good']), n, c['bp'], c.get('chip_p', 1.0), c.get('kchip_p', 1.0), c.get('m7', True), c.get('capbase', 2)))
    res = {}; t = time.time()
    with mp.Pool(min(3, int(sys.argv[3]) if len(sys.argv) > 3 else 3)) as p:
        for name, out in p.imap_unordered(work, jobs):
            res[name] = out
            for m, s in out.items(): print(line(name, m, s), flush=True)
    json.dump(res, open(fn.replace('.json', '_out.json'), 'w'), indent=1)
    print('done %.0fs' % (time.time() - t), flush=True)
