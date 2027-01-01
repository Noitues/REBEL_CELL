D = 'D:/rc_tmp/combat_concepts/D4_M7/'
def sub(fn, a, b, cnt=1):
    s = open(D + fn).read()
    assert s.count(a) == cnt, (fn, a[:60], s.count(a))
    s = s.replace(a, b); open(D + fn, 'w').write(s)
F = 'm7run.py'
sub(F, '"""M6 experiment runner (m5run + F2 / kchip metrics).', '"""M7 experiment runner (m6run + the M7 rules: m7 pools, rank_top / rank_sockets, pick chip / card / mix, home_noinf; win-length, INFECTED, Bug metrics).')
sub(F, "    s['peak_inf'] = round(sum(c.get('peak_inf', 0) for c in cs) / n, 2); s['schem_end'] = round(sum(c.get('schem_end', 0) for c in cs) / n, 1)\n",
    "    s['peak_inf'] = round(sum(c.get('peak_inf', 0) for c in cs) / n, 2); s['schem_end'] = round(sum(c.get('schem_end', 0) for c in cs) / n, 1)\n"
    "    s['inf_held'] = round(stt.mean(stt.mean(c['inf']) for c in cs if c['inf']), 2)            # INFECTED held, mean over each campaign's closed netruns\n"
    "    s['bugs_run'] = round(sum(c['bugsum'] for c in cs) / max(1, sum(c['nbugrun'] for c in cs)), 3)\n"
    "    w = sorted(c['runs'] for c in cs if c['outcome'] == 'WIN')\n"
    "    s['win_runs'] = round(stt.mean(w), 1) if w else None; s['win_med'] = w[len(w) // 2] if w else None; s['win_min'] = w[0] if w else None\n"
    "    s['win_p10'] = w[len(w) // 10] if w else None; s['win_lt8'] = sum(1 for x in w if x < 8)\n"
    "    s['held_end'] = round(stt.mean(c['owned'] for c in cs), 2); s['held_win'] = round(stt.mean(c['owned'] for c in cs if c['outcome'] == 'WIN'), 2) if w else None\n"
    "    s['ncards'] = round(sum(c.get('ncards', 0) for c in cs) / n, 2); s['rank_low'] = round(sum(c.get('rank_low', 0) for c in cs) / n, 2)\n"
    "    s['home_hits'] = round(sum(c['home_hits'] for c in cs) / n, 2)\n")
sub(F, "    name, cfg, lever, modes, n, bp, chip_p, kchip_p = job\n", "    name, cfg, lever, modes, n, bp, chip_p, kchip_p, m7 = job\n")
sub(F, "    bank = CP.Bank(CP.CFG['NBANK'], chip_p=chip_p, kchip_p=kchip_p); out = {}\n", "    bank = CP.Bank(CP.CFG['NBANK'], chip_p=chip_p, kchip_p=kchip_p, m7=m7); out = {}\n")
sub(F, "        jobs.append((c['name'], cfg, lev, c.get('modes', ['careful', 'plan', 'hungry']), n, bp, c.get('chip_p', 0.5 if lev.get('station') else 0.0), c.get('kchip_p', 0.0)))\n",
    "        jobs.append((c['name'], cfg, lev, c.get('modes', ['careful', 'plan', 'hungry']), n, bp, c.get('chip_p', 0.5 if lev.get('station') else 0.0), c.get('kchip_p', 0.0), c.get('m7', False)))\n")
sub(F, "    with mp.Pool(3) as p:", "    with mp.Pool(int(sys.argv[3]) if len(sys.argv) > 3 else 3) as p:")
sub(F, "def line(name, m, s):\n    return ('%-26s", "def line(name, m, s):\n    return ('%-26s %-8s loss %5.1f win %5.1f att %s med %s winruns %s/%s min %s raids %4.1f clean %.2f hh/raid %.2f inf %.2f bugs %.3f held %s cards %.2f chips %.2f r3@%s rlow %.2f' % (\n        name, m, s['loss'], s['win'], s['att'], s['med'], s['win_runs'], s['win_med'], s['win_min'], s['raids'], s['clean_rate'], s['home_hits_raid'], s['inf_held'], s['bugs_run'], s['held_end'], s['ncards'], s['chips'], s['rank3_med'], s['rank_low']))\n\n\ndef line_m6(name, m, s):\n    return ('%-26s")
print('ok')
