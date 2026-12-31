# D4-E12b: confirmation of the E12 rule (game-v2, overnight 2026-10-29)

Brief: `D:/rc_tmp/gdd_v2/briefs/E12b_confirm.md`. Base: E12 (`D4_E12/sim.py`, `tuning/fast.py`) plus N1 (`D4_N1/netrun2.py`, its no-Adjuster patch).
Verdict: **ADOPT the chosen rule (Trigger fires ring +2 only, SET, Router climax width 3) with the Rack fix: the ring +2-only limit applies in Router fights only.
Elites and both Racks keep the E11 Trigger (ring +1 or +2).** The gap passes the brief's test at 70 paired seeds. Survival is in band for greedy. Lookahead-2 is 87 %,
not near 100 %, which is the same known miss E11 has on generated maps.

## Files
- `sim.py`: E12's sim with (a) N1 patch A (`'N-'` = the same fight with no Adjuster), (b) `tools/patch_rack.py`: `E_T2EX` (nodes where trig2 still allows a
  ring +1 Trigger) and node `'K'` (the layer-4 Rack: the Elite lineup, `E_KRACK`). Defaults leave E12 unchanged. `python sim.py --selftest`: PASS (`selftest_sim.txt`).
- `fast.py`: E12's planners plus `tools/patch_hide.py` (`E_HIDE=1`, the default). The planners no longer see a wave's sectors early: at each root decision they
  plan on a copy whose waves not yet on the board get guessed sectors (same kinds and widths, seeded). The chosen line is then replayed on the real state.
- `fights.py`: fight pools (`pools/TAG.jsonl`, one line per fight at hp 999). `report_b.py`: N1 composer on generated maps (regime `third`, REST, no jack out;
  `survival.jsonl`). `gap.py`: the gap table (`gap.json`, `gap_table.txt`). `tools/split.py`: gap by seed block. `tools/pm.py`: pool means.
- `tools/selftest_e12b.py` -> `selftest_e12b.txt` (PASS). `run_*.sh`, `cap_*.sh`, `log_*.txt`: the runs as executed.

## Pool tags
gap_off / gap_ch / gap_tw = E11 (`E_E12=off`, width 4) / chosen (`trig2,set`, width 3) / runner-up (`twl,set`, width 4), Router with Adjuster.
ch = chosen (N, N-, E, R). ch_ex / ch_exall = chosen + exemption at K,R / E,K,R. fx = chosen + exemption at E,K,R (the fix, lookahead-2 pools).
ch_cu2, ch_xw0, ch_ahp6, ch_ecu2, ch_ecu2w5, ch_rcu2w5, ch_eahp6, fx_xw0 = Rack and Elite levers (greedy). tw / off = runner-up and E11 netrun pools (greedy, novice).
