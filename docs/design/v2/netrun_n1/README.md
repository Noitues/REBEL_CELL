# D4-N1 netrun sim (game-v2; Shifting Waves E11 combat on generated maps)

Brief: `D:/rc_tmp/gdd_v2/briefs/N1_netrun.md`. Base: game-v2 at 6d1a1c72, `docs/design/v2/waves_e11/` (read-only; copied here).
Results: `census.md` (tables for tasks 1-5) and `census.json` (every number in them). Fight pools: `fights.jsonl` (one line per fight played).

## Files
- `sim.py`: E11's sim.py with three additions, combat rules otherwise unchanged (patches in `tools/patch_n1a.py`, `patch_n1b.py`, `patch_n1c.py`):
  - a node with a trailing `-` (`'N-'`, `'E-'`, `'R-'`) is the same fight with **no Adjuster** (same lineup draws; no strikes, no ward, no Adjuster-kill
    win, so the fight runs to the lineup end; `adj_down()` replaces the four "Adjuster dead = win" checks);
  - `E_TIER=1..4`: the per-tier table (`TIER_TABLE`) sets knob defaults; an explicit `E_*` still wins. T1 = E11;
  - `E_HEATCLX` / `E_HEATCLW`: climax +units / +width knobs (measured for task 5, not recommended).
- `fast.py`: E11's `tuning/fast.py` (policies greedy / lookahead-2 / novice), paths pointed here.
- `fights.py`: plays a fight pool (`python fights.py TAG POLICY NODE SEED0 SEED1 PROCS`, env picks the variant) at hp 999.
- `netrun2.py`: the map generator port (`gen_map`), the route chooser (`plan_next`), the netrun composer (`compose`, extraction), the old path (`compose_fixed`).
- `report.py` (tasks 1-3), `report_tiers.py` (tasks 4-5), `tables.py` (census.md). `netrun.py`: E11's netrun.py, unused (reference).
- `tools/`: `selftest_n1.py`, `validate.py`, `mapstats.py`, `pools.py`, the patch scripts. `run_*.sh` / `log_*.txt`: the sweeps as run.

## Method
- **Fight pools.** Each fight seed is played once by each combat policy at hp 999 and its HP loss stored. A netrun draws each fight from the pool of its kind
  (Router / Elite lineup / Rack lineup, with or without the Adjuster, per tier). Run HP 30 carries over; a fight whose loss reaches the HP left kills the operative.
  This equals a carried netrun because greedy, lookahead-2 and the novice choose lines on HP lost this turn (plus next turn for lookahead-2) and never on the HP
  left: `tools/validate.py` replayed 80 pool fights at 4-8 HP (greedy N, novice N, greedy Rack): 0 mismatches (death exactly when the pool loss >= HP, same loss
  otherwise). Netruns per variant: 1000 generated maps (the brief's 40-60 per policy is the fight pool size: 30-150 fights per kind). CIs: 5-95 % over
  20-30 bootstraps of every pool (300 netruns each).
- **Map.** Port of `scripts/core/map_generator.gd` + `map_v2.gd` (draw order kept, Python RNG): 7 layers of 2-4 nodes, one final Rack (layer 7), a
  Rack on one node of layer 4 (optional: every map has a path around it), one Mainframe in 3-5, one Elite per layer 3-6, Terminals 25 % of the rest; v2: one REST in
  layers 4-5 (else 3-6, a Router when no Terminal is free: 68 % land in layer 5), an extra REST by tier (0 / 15 / 35 / 35 %), a WORKSHOP from T2 (90 %), a CACHE (60 %).
  Over 2000 maps: 4.6 fights on the least-fight path, 6.8 on the most, 17.6 paths. Terminal, Mainframe, CACHE, WORKSHOP: non-fight, no effect on HP. REST heals 9
  (GDD 30 %).
- **Route chooser.** greedy / lookahead-2: at each fork, every remaining path is scored with the policy's own mean loss per node kind; a path is safe when the
  expected HP on arrival at the final Rack is above the Rack pool's 80th-percentile loss + 1; among safe paths the one with the most route value wins
  (Router 1, Elite 2, layer-4 Rack 3, Terminal 0.6, Mainframe / CACHE 0.8, WORKSHOP 0.5, REST 0.3; a stand-in for the rewards the sim does not have), else the
  path with the most expected HP. Novice: myopic, the most valuable next node, minus 3 for an Elite / Rack under 15 HP, minus 2 for any fight under 9 HP,
  plus 2 for a REST under 21 HP, a random 0-0.5 jitter.
- **Extraction.** After winning the layer-4 Rack, JACK OUT when HP < X (the run ends; counted as survived, not cleared). The planner also treats the layer-4
  Rack as an exit on paths where it would be under X there.

## Run
- `python sim.py --selftest` (E11's full selftest: PASS after the patches) and `python tools/selftest_n1.py` (no-Adjuster preview == resolve 1403 END TURN
  options, seeded replays, defaults unchanged, 12000 maps' invariants: PASS).
- `python fights.py TAG POLICY NODE 1 151 3` with env (for example `E_TIER=3`); then `python report.py 1000 t1|t2|t3`, `python report_tiers.py 1000`, `python tables.py`.

## Results in one screen (all from census.md; regime = the recommended Adjuster regime unless stated)
- **Task 1 (C7).** Generated maps cost survival against the old path: lookahead-2 84 % (CI 80-90; old path 98 %), greedy 83 % (74-86; old 87 %), novice 8 %
  (4-11; old 17 %), E11 Adjuster-everywhere. Fights per run 6.2 / 5.2 / 4.3; HP on arrival at the final Rack 17 / 21 / 9 (old path 27 / 24 / 16). 85-90 % of
  good / okay deaths happen at the final Rack, whose Adjuster is the biggest single HP source (greedy Rack 8.85 pips with, 3.20 without).
- **Task 2 (change 1).** JACK OUT under X HP after the layer-4 Rack: survival lifts a little for good / okay (+1 to +5 points) at a real cost in clears, and a lot
  for the novice (11 -> 23 % at X = 9, 32 % at X = 18). Pushing on from the layer-4 Rack kills 43-53 % of good / okay operatives at 1-8 HP, 17-31 % at 9-17,
  6-19 % at 18+; the novice dies 77-92 % when pushing at any HP under 18. Proposed threshold: **9 HP** (30 % of run HP = one PATCH).
- **Task 3 (C2).** All three regimes keep good and okay in band; only the regimes with fewer Adjusters bring the novice into its band. Recommended: **Elite and
  both Racks always, 1 in 3 Routers, flagged on the map** (good 7.6 %, okay 9.6 %, novice 22.3 % per normal fight).
- **Task 4 (change 3).** `E_TIER`: T2 normal climax 3 / 6; T3 + waves of 3 / width 5; T4 + waves of 3 / full ring. Greedy normal fight 2.87 -> 3.75 -> 5.27
  -> 7.18 pips (steps x1.31, x1.41, x1.36), survival 84 -> 80 -> 61 -> 36 % with the starting deck. Lookahead-2 barely moves (no-Adjuster Router 2.2 -> 2.8 ->
  2.8 -> 2.9, n 10-40). No measured lever gives a finer step (see open questions).
- **Task 5 (C8).** Heat 50 / ICE 7 = **the Adjuster runs 2 of 3 Routers instead of 1 of 3** (flagged on the map): greedy x1.11 (T1), x1.16 (T2, T3), x1.18 (T4);
  survival -0.4 / -1.8 / -4.8 / -6.7 points. Inert or off-target candidates are in the table (step mix x0.97, Packet hit +1 x1.04, climax width +1 x1.07,
  climax +1 unit +1 width x1.11 (saturates at T2+), waves of 3 x1.27, Adjuster in every Router x1.23).
