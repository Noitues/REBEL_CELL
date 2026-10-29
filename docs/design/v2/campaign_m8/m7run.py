"""M7 experiment runner (m6run + the M7 rules: m7 pools, rank_top / rank_sockets, pick chip / card / mix, home_noinf; win-length, INFECTED, Bug metrics). python m5run.py CONFIG.json N -> CONFIG_out.json + lines. Config = list of {name, cfg, lever, chip_p, bp, modes}."""
import sys, json, time, copy, statistics as stt, multiprocessing as mp
sys.dont_write_bytecode = True

M5 = dict(home_table=[5, 10, 13, 25, 25], clean_rule='sites', inf_hand_cap=2, no_deploy_jamb=True, no_patrol=True, breach_t3=True, station=True, cool=True, cool_reserve=50)
BP7 = {0: 0.7255, 1: 0.5659, 2: 0.4465}           # breach.py: 7-fight ladder, greedy, T4 veteran, Elite chip p 0.5 x0.64
BP7_NOCHIP = {0: 0.7103, 1: 0.5416, 2: 0.3971}
BP5 = {0: 0.922, 1: 0.787, 2: 0.643}              # M4's (5 fights)
M4LEV = dict(home_table=[5, 10, 13, 29, 25])
def rack(m): return {str(k): int(round(v * m)) for k, v in {1: 10, 2: 17, 3: 29, 4: 50}.items()}
BASE_CFG = {'PLAN': [4, 3, 2], 'RACK_SCH': rack(1.15)}      # M6 baseline = M5 with Racks x1.15 of the sim base 10 / 17 / 29 / 50 (12 / 20 / 33 / 58 in sim units)


def analyse(cs):
    n = len(cs); f = lambda o: round(100 * sum(1 for c in cs if c['outcome'] == o) / n, 1)
    s = dict(n=n, breached=f('BREACHED'), city_lost=f('CITY LOST'), win=f('WIN'), stall=f('TIMEOUT'))
    s['loss'] = round(s['breached'] + s['city_lost'], 1)
    reached = sorted(c['first_breach'] for c in cs if c.get('first_breach'))
    s['att'] = round(stt.mean(reached), 1) if reached else None; s['med'] = reached[len(reached) // 2] if reached else None
    s['reach'] = round(100 * len(reached) / n, 1)
    R = max(1, sum(c['raids'] for c in cs))
    s['raids'] = round(sum(c['raids'] for c in cs) / n, 2)
    s['clean_rate'] = round(sum(c.get('cleans', 0) for c in cs) / R, 3)
    s['home_hits_raid'] = round(sum(c['home_hits'] for c in cs) / R, 3)
    s['clean_sch_camp'] = round(sum(c.get('clean_sch', 0) for c in cs) / n, 1)
    s['rank_station_camp'] = round(sum(c.get('rank_station', 0) for c in cs) / n, 2)
    s['stationings'] = round(sum(c.get('stationings', 0) for c in cs) / n, 2)
    s['wounds'] = round(sum(c.get('wounds', 0) for c in cs) / n, 2)
    s['recalls'] = round(sum(c.get('recalls', 0) for c in cs) / n, 2)
    s['idles'] = round(sum(c.get('idles', 0) for c in cs) / n, 2)
    s['deaths'] = round(sum(c['deaths'] for c in cs) / n, 2); s['jacks'] = round(sum(c['jacks'] for c in cs) / n, 2)
    s['reclaims'] = round(sum(c['reclaims'] for c in cs) / n, 2); s['runs'] = round(stt.mean(c['runs'] for c in cs), 1)
    s['chips'] = round(sum(c.get('chips', 0) for c in cs) / n, 2); s['cool_n'] = round(sum(c.get('cool_n', 0) for c in cs) / n, 2)
    r3 = [c['rank3_at'] for c in cs if c.get('rank3_at')]
    s['rank3_mean'] = round(stt.mean(r3), 1) if r3 else None; s['rank3_med'] = sorted(r3)[len(r3) // 2] if r3 else None
    s['rank3_share_of_att'] = None
    br = {}
    for c in cs:
        if c.get('breach_rank') is not None: br[c['breach_rank']] = br.get(c['breach_rank'], 0) + 1
    tot = sum(br.values()) or 1
    s['breach_rank'] = {str(k): round(100 * v / tot, 1) for k, v in sorted(br.items())}
    # attempts between first Rank 3 and first breach launch (binding of Rank 3)
    gap = [c['first_breach'] - c['rank3_at'] for c in cs if c.get('first_breach') and c.get('rank3_at')]
    s['gap_rank3_to_breach'] = round(stt.mean(gap), 1) if gap else None
    s['gap0_share'] = round(100 * sum(1 for g in gap if g <= 1) / len(gap), 1) if gap else None
    for k in ('rack', 'cyc', 'clean'): s['inc_' + k] = round(sum(c['inc'][k] for c in cs) / n, 1)
    hh_ = [sum(c['hit_hist'][i] for c in cs) for i in range(5)]; tt_ = max(1, sum(hh_)); s['hit_hist'] = [round(100 * x / tt_, 1) for x in hh_]
    s['final_heat'] = round(stt.mean(c['heat'] for c in cs), 1)
    s['kchips'] = round(sum(c.get('kchips', 0) for c in cs) / n, 2); s['repairs'] = round(sum(c.get('repairs', 0) for c in cs) / n, 2)
    s['sites_lost'] = round(sum(c.get('sites_lost', 0) for c in cs) / n, 2); s['fell'] = round(sum(c.get('fell', 0) for c in cs) / n, 2)
    s['loss_pct_sites'] = round(100 * sum(c.get('sites_lost', 0) for c in cs) / max(1, sum(c['raids'] for c in cs)), 1)   # Sites lost per 100 raids
    s['tight_rate'] = round(sum(c.get('tight', 0) for c in cs) / R, 3)
    s['rank_wait'] = round(sum(c.get('rank_wait', 0) for c in cs) / n, 2); s['rank_wait_share'] = round(100 * sum(1 for c in cs if c.get('rank_wait', 0) > 0) / n, 1)
    s['spent_repair'] = round(sum(c['spent']['repair'] for c in cs) / n, 1); s['spent_cool'] = round(sum(c.get('spent_cool', 0) for c in cs) / n, 1)
    s['spent_home'] = round(sum(c['spent']['home'] for c in cs) / n, 1); s['spent_clean'] = round(sum(c['spent']['clean'] for c in cs) / n, 1)
    s['peak_inf'] = round(sum(c.get('peak_inf', 0) for c in cs) / n, 2); s['schem_end'] = round(sum(c.get('schem_end', 0) for c in cs) / n, 1)
    s['inf_held'] = round(stt.mean(stt.mean(c['inf']) for c in cs if c['inf']), 2)            # INFECTED held, mean over each campaign's closed netruns
    s['bugs_run'] = round(sum(c['bugsum'] for c in cs) / max(1, sum(c['nbugrun'] for c in cs)), 3)
    w = sorted(c['runs'] for c in cs if c['outcome'] == 'WIN')
    s['win_runs'] = round(stt.mean(w), 1) if w else None; s['win_med'] = w[len(w) // 2] if w else None; s['win_min'] = w[0] if w else None
    s['win_p10'] = w[len(w) // 10] if w else None; s['win_lt8'] = sum(1 for x in w if x < 8)
    s['held_end'] = round(stt.mean(c['owned'] for c in cs), 2); s['held_win'] = round(stt.mean(c['owned'] for c in cs if c['outcome'] == 'WIN'), 2) if w else None
    s['ncards'] = round(sum(c.get('ncards', 0) for c in cs) / n, 2); s['rank_low'] = round(sum(c.get('rank_low', 0) for c in cs) / n, 2)
    s['home_hits'] = round(sum(c['home_hits'] for c in cs) / n, 2)
    return s


def work(job):
    import h, campaign as CP
    name, cfg, lever, modes, n, bp, chip_p, kchip_p, m7, capbase = job
    if not hasattr(CP, '_CFG0'): CP._CFG0 = copy.deepcopy(CP.CFG)
    CP.CFG.clear(); CP.CFG.update(copy.deepcopy(CP._CFG0))
    CP.CFG.update({k: (tuple(v) if k == 'PLAN' else ({int(a): b for a, b in v.items()} if k in ('RACK_SCH', 'RACK_H') else v)) for k, v in cfg.items()})
    bank = CP.Bank(CP.CFG['NBANK'], chip_p=chip_p, kchip_p=kchip_p, m7=m7, capbase=capbase); out = {}
    for m in modes:
        cs = h.campaigns(n, m, bank, dict(lever), {int(k): v for k, v in bp.items()})
        out[m] = analyse(cs)
    return name, out


def line(name, m, s):
    return ('%-26s %-8s loss %5.1f win %5.1f att %s med %s winruns %s/%s min %s raids %4.1f clean %.2f hh/raid %.2f inf %.2f bugs %.3f held %s cards %.2f chips %.2f r3@%s rlow %.2f' % (
        name, m, s['loss'], s['win'], s['att'], s['med'], s['win_runs'], s['win_med'], s['win_min'], s['raids'], s['clean_rate'], s['home_hits_raid'], s['inf_held'], s['bugs_run'], s['held_end'], s['ncards'], s['chips'], s['rank3_med'], s['rank_low']))


def line_m6(name, m, s):
    return ('%-26s %-8s loss %5.1f (B %4.1f C %4.1f) win %5.1f stall %4.1f att %s med %s raids %4.1f clean %.2f hh %.2f cSch %5.1f rkSt %.2f D %.2f R %.2f idle %.2f chips %.2f kch %.2f cool %.2f rep %.2f lost %.2f fell %.2f tight %.2f r3@%s rw %.1f/%s%% brk%s' % (
        name, m, s['loss'], s['breached'], s['city_lost'], s['win'], s['stall'], s['att'], s['med'], s['raids'], s['clean_rate'], s['home_hits_raid'], s['clean_sch_camp'], s['rank_station_camp'], s['deaths'], s['reclaims'], s['idles'], s['chips'], s['kchips'], s['cool_n'], s['repairs'], s['sites_lost'], s['fell'], s['tight_rate'], s['rank3_med'], s['rank_wait'], s['rank_wait_share'], s['breach_rank'].get('3')))


if __name__ == '__main__':
    fn = sys.argv[1]; n = int(sys.argv[2]); jobs = []
    for c in json.load(open(fn)):
        lev = c.get('lever', 'M5'); lev = dict(M5) if lev == 'M5' else (dict(M4LEV) if lev == 'M4' else dict(lev or {}))
        for k, v in (c.get('lever_set') or {}).items():
            if v is None: lev.pop(k, None)
            else: lev[k] = v
        cfg = dict(BASE_CFG); cfg.update(c.get('cfg', {}))
        bp = c.get('bp') or BP7
        jobs.append((c['name'], cfg, lev, c.get('modes', ['careful', 'plan', 'hungry']), n, bp, c.get('chip_p', 0.5 if lev.get('station') else 0.0), c.get('kchip_p', 0.0), c.get('m7', False), c.get('capbase')))
    res = {}; t = time.time()
    with mp.Pool(int(sys.argv[3]) if len(sys.argv) > 3 else 3) as p:
        for name, out in p.imap_unordered(work, jobs):
            res[name] = out
            for m, s in out.items(): print(line(name, m, s), flush=True)
    json.dump(res, open(fn.replace('.json', '_out.json'), 'w'), indent=1)
    print('done %.0fs' % (time.time() - t))
