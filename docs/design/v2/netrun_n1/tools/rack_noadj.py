"""open-question probe: regime 'third' but the final Rack without the Adjuster (1000 generated netruns per policy, T1 pools)"""
import sys; sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1')
import report as R, netrun2 as nr, statistics as stt
orig = nr.adj_in
nr.adj_in = lambda kind, flag, regime: False if kind == 'F' else orig(kind, flag, regime)
for p in R.POLS:
    pools = {sn: R.pool('base', p, sn) for sn in ('N', 'N-', 'E', 'R-')}; pools['R'] = pools['R-']     # planner sees the no-Adjuster Rack
    s = R.summ(R.runs(None, p, 'third', 1000, pools=pools))
    print(p, 'final Rack without the Adjuster: survive', s['survive'], 'fights', s['fights'], 'rack4', s['rack4'], 'hp_final_in', s['hp_final_in'], 'died_at', s['died_at'])
