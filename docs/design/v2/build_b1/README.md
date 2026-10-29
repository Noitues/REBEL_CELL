# D4-B1 build hooks + INFECTED Bug cards (game-v2, Shifting Waves E11 + N1)

Brief: `D:/rc_tmp/gdd_v2/briefs/B1_build_hooks.md`. Base: D4_N1's `sim.py` / `fast.py` / `netrun2.py` / `report.py` (copied here, paths repointed;
N1's README kept as `README_N1.md`), game-v2 at f1ecde7c (read-only). Results: `b1.md` (tables) and `b1.json` (every number in them).

## Hooks added to sim.py (`tools/patch_b1.py`; every hook is off by default, so E11 + N1 are unchanged)
- **Firmware socket** `E_FW='chip:slice,...'` (one chip per tower slice; Breaker slice indices 0 BURST, 1 SHIELD, 2 TURRET, 3 SHIELD, 4 BURST, 5 REPAIR).
  Chips: `shot` = +`E_FWSHOT` (1) gun shot on that slice; `block` = +`E_FWBLOCK` (1) block on every landing it takes.
  Placeholder used for the veteran: **shot** (the GDD's first set is the reward slices; RAILGUN = BURST + 1 shot).
- **Daemon** `E_FREESOAK=n` (FREE SOAK): the first n soaked landings of each fight cost the slice nothing (the pips still miss run HP).
  One Daemon = 1; the second Daemon of the T4 veteran is the same placeholder repeated (= 2).
- **Rank reward**: +1 run HP pip per rank, applied in the netrun composer (run HP 30 + Rank; REST still heals 9 = 30 % rounded down).
- **Bug card** `E_BUG=n` (INFECTED in the combat deck, critic change 3): 0 RAM; when drawn it takes the draw (no replacement), drains `E_BUGDRAIN` (1) RAM
  this turn and exhausts (never in hand or discard). With the default RAM refund ('ram') no other draw path can meet it.

## Typical veteran (calls)
| tier | rank | build | env |
|---|---|---|---|
| T2 | 1 | 1 chip + 1 Daemon, run HP 31 | `E_FW=shot:0 E_FREESOAK=1` |
| T3 | 2 | 2 chips + 1 Daemon, run HP 32 | `E_FW=shot:0,shot:4 E_FREESOAK=1` |
| T4 | 3 | 3 chips + 2 Daemons (placeholder repeated), run HP 33 | `E_FW=shot:0,shot:4,shot:2 E_FREESOAK=2` |

## Method (N1's, unchanged)
Fight pools: each fight seed played once per policy at hp 999 (`fights.py TAG POLICY NODE N0 N1 PROCS`, env = the variant; `B1_Q` names the output file).
Seeds 1..n are the same seeds as N1's starting-deck pools, so build vs starting deck is paired. Netruns compose pool fights on 1000 generated maps
(`netrun2.gen_map`, Adjuster regime third, REST 9, no jack out), with N1's route chooser; CI = 5-95 % over 20 pool bootstraps x 300 netruns.
"Fixed path" = the old census path (N, N, E, N, REST, Rack), which removes the route chooser's response to a stronger build (it takes more fights when
fights are cheaper, so generated-map survival understates a build).
Pool sizes are smaller than N1's (CPU shared with E12b): greedy N 30 / N- 30 / E 25 / R 25; the build sweep 20 / 20 / 15 / 15; lookahead-2 6 per node.

## Files
- `sim.py` (patched), `fast.py`, `fights.py`, `netrun2.py`, `report.py` (N1's, repointed).
- `b1_report.py` -> `b1.json`; `b1_tables.py` -> `b1.md`.
- `fights_n1.jsonl` (N1's pools, copy), `fights_greedy.jsonl`, `fights_look.jsonl`, `fights_sweep.jsonl` (B1 pools); `fights.jsonl` = their merge (rebuilt by b1_report.py).
- `run_greedy.sh`, `run_look.sh`, `run_sweep.sh` (+ `log_*.txt`): the queues as run.
- `tools/selftest_b1.py` + `run_selftest3.sh` -> `selftest_b1.txt`; `selftest_e11.txt` (E11 selftest, hooks off), `selftest_e11_hooks.txt` (hooks on).

## Run
`bash run_selftest3.sh`; `python sim.py --selftest`; the three queues; `python b1_report.py 1000`; `python b1_tables.py`.

## Queues as run (2 procs each)
`run_greedy.sh` (veterans T2-T4, Bugs T1/T3), `run_look.sh` (lookahead-2 T2-T4 start + veteran, Bug 2 at T1), `run_sweep.sh` + `run_sweep2.sh`
(build-size sweep), `run_bugtop.sh` (greedy Bug pools to N 100 / N- 100 / E 40 / R 40 at T1, N 60 / N- 80 at T3), `run_lookbug.sh` (lookahead-2 Bugs),
`run_gtop.sh` (greedy veterans to N 61 / N- 61 / E 41 / R 41, then the novice for every B1 cell), `run_looktop.sh` (lookahead-2 T3 to 12 per node;
stopped at the time cap: s3t3 E / R / N and v3t3 E / R reached 12, v3t3 N / N- stayed at 6).
Selftests: `selftest_b1.txt` (8 hook sets, all PASS), `selftest_e11.txt` (hooks off, PASS), `selftest_e11_hooks.txt` (chips + FREE SOAK on, PASS),
`selftest_e11_hooks_bug.txt` (with a Bug: E10's early-turn hand/RAM check fails by construction, a Bug takes a draw and 1 RAM; everything else none).
