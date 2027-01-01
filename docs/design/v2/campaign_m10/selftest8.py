"""M8 selftest: selftest7 (M7, M6, M5, M4, M3) still passes, plus the M8 checks: (c1) a socket is capacity (a run never holds more chips than base + sockets;
sockets add nothing without an earned chip; capbase None / 99 reproduce the M7 behaviour with no sockets), (c2) the breach levers order correctly
(full-ring waves, 8 fights, Core HP, Adjuster HP 12 each lower survival and never raise it), (c3) the Adjuster-HP-12 pools load for T3.
python selftest8.py"""
import sys, subprocess, os, json
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
log = []; bad = []
def chk(n, ok):
    log.append((n, ok))
    if not ok: bad.append(n)
env = dict(os.environ, TEMP='D:/rc_tmp/tmp', TMP='D:/rc_tmp/tmp')
if '--skip7' not in sys.argv:
    r = subprocess.run([sys.executable, os.path.join(HERE, 'selftest7.py')], capture_output=True, text=True, cwd=HERE, timeout=3500, env=env)
    open(os.path.join(HERE, 'selftest7.txt'), 'w').write(r.stdout + r.stderr[-2000:])
    chk('selftest7.py (M7 .. M3) still passes', 'M7 SELFTEST PASS' in r.stdout and r.returncode == 0)
import campaign as CP, m1_core as C
# (c1) capacity
def recs(capbase, sock, n=400):
    b = CP.Bank(n, chip_p=1.0, kchip_p=1.0, m7=True, capbase=capbase)
    return b.cell(3, 0, 0, 0, 'hungry', sock, 0)
for capbase, sock in ((1, 0), (1, 2), (2, 0), (2, 2)):
    mx = max(r.get('chips', 0) for r in recs(capbase, sock))
    chk('(c1) capacity: base %d + %d sockets -> no run holds more than %d chips (max seen %d)' % (capbase, sock, capbase + sock, mx), mx <= capbase + sock)
m10 = max(r.get('chips', 0) for r in recs(1, 0)); m12 = max(r.get('chips', 0) for r in recs(1, 2))
chk('(c1) the extra sockets matter only when earned chips exceed the base slots (base 1: max %d; with 2 sockets: max %d)' % (m10, m12), m12 > m10 >= 1)
none_ = recs(None, 0); big = recs(99, 0)
chk('(c1) no capacity (None) and a cap of 99 give identical runs (no sockets)', json.dumps(none_, sort_keys=True, default=str) == json.dumps(big, sort_keys=True, default=str))
chk('(c1) a socket adds no chip by itself: a run with no Elite / Rack win holds 0 chips at Rank 3 (capbase 2, 2 sockets)', all(r.get('chips', 0) == 0 for r in recs(2, 2) if r['elites'] == 0 and not r['k_won']))
chk('(c1) deterministic: the same bank draws the same runs twice', json.dumps(recs(2, 2, 200), sort_keys=True, default=str) == json.dumps(recs(2, 2, 200), sort_keys=True, default=str))
# (c2) breach levers
import breach8 as B
T = B.table()
for k in (0, 1, 2):
    chk('(c2) breach k=%d: full ring (w6) < M7 and Adjuster HP 12 (h12) < M7' % k, T['w6|core1.00|f7'][k] < T['m7|core1.00|f7'][k] and T['h12|core1.00|f7'][k] < T['m7|core1.00|f7'][k])
    chk('(c2) breach k=%d: 8 fights <= 7 fights and Core +25 %% <= Core x1.0 for every pool set' % k, all(T['%s|core1.00|f8' % s][k] <= T['%s|core1.00|f7' % s][k] and T['%s|core1.25|f7' % s][k] <= T['%s|core1.00|f7' % s][k] for s in ('m7', 'w6', 'h12')))
chk('(c2) breach odds fall with INFECTED 0 -> 1 on every pool set', all(T['%s|core1.00|f7' % s][0] > T['%s|core1.00|f7' % s][1] for s in ('m7', 'w6', 'h12')))
# (c3) T3 h12 tags
import m2_core as M
chk('(c3) h12 T3 pools present (N, E, R, 60 each)', all(len(M.ALL.get(('h12t3', 'greedy', n), {})) >= 60 for n in ('N', 'E', 'R')))
print('\n'.join('%s %s' % ('ok  ' if ok else 'FAIL', n) for n, ok in log))
print('M8 SELFTEST PASS (%d checks)' % len(log) if not bad else 'M8 SELFTEST FAIL: %s' % bad)
