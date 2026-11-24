# STATE — city (PERF5f) — 2026-11-24

Branch port-b/perf5f (base 09e42b554). Status: HANDOFF (thresholds partly met; see the table). DECISIONS "PERF5f".

## Table (perf_flow_probe, seed 7, 1920x1080, windowed; ms unless noted; machine noise is +-20 % run to run)
| Threshold (PERF4 + 10 %) | Limit | Before (overnight / base1) | After, best run (trace9) | After, later clean runs (final1* / final2**) |
|---|---|---|---|---|
| boot to title | 16.6 s | 17.2 / 18.6 s | 17-18.1 s (not changed) | 20.4* / 29** s (machine glitch) |
| first fight, worst intent | 55 | go 66 | go ~55 | 55* / 55** |
| fight moves, mean frame | 56 | 67.8 / 75.9 | 54.5 | 73.9* / 73.8** (title idle frame also 1.5x slower: noisy) |
| reward (card pick intent) | 138 | 196 | n/a (no intent log in trace9) | 137* (113-137) |
| street return worst (rest_settle) | 470 | 779 / 776 | 499 (417-469 on 7 of 8) | 665* / 1333** |
| back to map worst | 290 | 388 / 310 | 321 | 360* / 2879** |
| map_steady mean | 10 | 15.5 / 10.9 | 10.1 | 13.0* / 14.8** |
| map_steady hitch | 100 | 797 / 735 | 28 | 276* / 280** (the staged layers, fixed after: see below) |
| map idle p95 | 16.7 | 3.6 | ok | ok |
`*` = the run with `--shots=` (PNG saves land in the next phase: not a clean run). `**` = the machine was loaded (boot 29 s): not a valid run.
final3 (clean, after the map `city_built` change; boot 25.8 s = the machine was in its slow state: title idle frame 1.6 ms, fight idle 18 ms vs 14.7 in trace9):
fight moves 73.4, rest_settle 643, back_to_map 247 (met), map_steady mean 10.4 / max 43 / p95 13.4 (hitch met, mean 4 % over), reward 101-163, first-fight go 62.
Only trace9 (with --perf-trace) was a quiet run after the main fixes; the runs after it were on a slower machine state. No two quiet runs inside every
threshold exist yet: the "Done when" is NOT met. Re-run the probe on a quiet machine twice (`python tools/run_windowed.py --log <f> --timeout 900 -- --resolution 1920x1080 res://tools/b_capture/perf_flow_probe.tscn -- --seed=7`).

## What changed (all behind pure equivalence; no map / street / fight camera change)
- `CityPrismGrid` (new, `CityConfig.prism_grid_lots`): classify / beam_towers / hidden_prisms / plaza occupancy window / `_host_keys` read the prisms near
  the eye. Street camera step 21 ms -> ~5 ms. Test tests/unit/test_perf5_city.gd (answers equal the full walks).
- `_build_neon` walks the shown set once; `CityMapMarks` merges ribbon data without a mesh each (map marks ~70 ms -> less, not re-measured).
- `CityViewMotion` builds the map / street layers a step a frame (`CityMotionLayers.setup_steps`); `BMapView.city_built()` now also waits for them
  (a probe's map_steady starts after them; before this the last step, ~210 ms, landed inside map_steady in 2 of 3 runs).
- Probe: stops measuring before its own report print (that 0.3-0.7 s frame was counted as a map_steady hitch). `--freeze-fight` / VP census added.

## Open (what is left)
1. rest_settle ~420-500: `BStreetView._kit_compose` ~200 ms per room move (pure composer, a worker could run it ahead), `_sync_rooms3d` ~60, `_seat_city` 30-90
   (`BStreetStage._foreground_keys` / `_near_keys` still walk every prism on a memo miss: use CityPrismGrid.near / at_lot).
2. back_to_map ~320: `CityMapMarks.show_marks` ~190 (3 calls) + adding the kept map back to the tree ~80 in one frame.
3. Staged layers still land as ~210 / 135 ms steps (`_build_street_corp` traffic, `CityMotionSite.from_model`): a worker for the pure parts.
4. fight moves: city render of the cover is ~half the idle frame; the fight board rebuild (fv_rig 5, fv_page 3.5, fv_process 6, free 3, forecast 3 ms) unchanged.
5. boot +2-3 s vs PERF4 with no code cause found (+719 script lines); idle title frames are 1.3-1.5x slower than at PERF4: check the machine first.
6. tests/unit/test_perf1_exact.gd `test_wall_clash_by_grid_is_wall_clash_by_every_segment` fails alone (CityA2Features.wall_clash, COV1 code, not touched here).
Before / after crops of map, street, fight: only an "after" set exists (D:/rc_tmp/port_b/perf5/shots_after); no before set was captured.
