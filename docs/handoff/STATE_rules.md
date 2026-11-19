# STATE rules: PG4 parcels + buildings (HANDOFF)

Branch port-b/pg4-parcels (base 6f25d7bdc + merge of port-campaign-b c6d96f9cb, clean, imported twice).

## Done (uncommitted work is committed in the WIP commit below)
- Core: CityDraw, CityParcels (S4), CityBuildings (S5) in scripts/core/city; configs city_parcels.tres / city_buildings.tres + schemas; streams; smoke check `_pg4_city_parcels_config`; manifest entry; DECISIONS entry "PG4" (data contracts for art's raid-noir lane).
- Builder: `pg_parcels` switch; `_subdivide` skips block lots (Sites and Solace keep the whole-lot path), `_parcel_cells` emits one lot record per home lot with one prism per massing part; `CityA2Builder.pg_buildings(plan)`.
- Defaults pg_streets_graph / pg_heights_from_field / pg_parcels now TRUE; test_city_pg2 / test_city_streets / test_city_scale_pg0 adapted (switches-off baseline).
- Basements: BCitySource "cell_basements" -> BCityMap.cell_basements -> underground_edge lot "basements" -> Underground uses it (0 = no slab).

## Known state of tests (run t4, log D:/rc_tmp/port_b/pg4/t4.log)
Green: test_b_city_map, test_raid_compact, test_raid_layout_validator, test_art3_6w_raid_city, test_city_pg2, test_city_streets, test_city_scale_pg0.
RED (not known-art ones; need work):
- test_b_street_run: seats 70 % underground (wants 30-55 %), C3 frame span 48.6 > cap 44, and "Invalid access to key 'zone'" (Underground box lookups; probably my `levels > 0` skip removing basement slabs rooms expect: check test_city_underground volume lookup by bid; either keep a 1-level slab when a room is seated or keep levels >= 1).
- test_b_street_run_side: BASE_RUNS_SHA moved (expected with a new city; re-pin AFTER the rules outcome guard is understood), rules_outcome_unchanged hits the same 'zone' error.
- test_city_underground: room-in-volume ('zone'), frame rule C3 48.6 > 44 (the street runs differ; rules-outcome guard).
- test_raid_compact_view: target fills 0.393 of the plan frame (wants 0.28 +- 0.04): the compact raid window framing differs on the new city (art/view-owned?).
- test_city_parcels: BUILDING_DIGESTS is empty; run once, pin the printed digests (parcels digests are pinned from the probe: re-check), also unverified: every other assert in it has NOT been run yet (only the probe version ran).
Not run: schema smoke, validate_content, determinism of lots_for.

## Next
1. Run test_city_parcels, fix asserts / pin digests.
2. Diagnose the 'zone' error and the C3 frame span (street-run straightness: block polygons vs K_STREET cells; compare with PG3 on: those tests were green with only pg_streets_graph on, so the parcels path moved Sites' neighbours / tops: cell tops now the max over many prisms, `floors` of a lot = tallest building).
3. Smoke + validate to log files; instance budget at the map pose; windowed captures via tools/run_windowed.py into D:/rc_tmp/port_b/pg4/ (before = port-campaign-b c6d96f9cb, after = this branch): city map pose, district, netrun street close + overview, raid plan; note how the old live-city street reads (coordinator: judge it via frontage parcels, art's E stage lands later).
4. Known-red from PG0 (9 zoom-to-street dolly tests, test_city3d_layout_rules spikes): not re-run; report which the new city fixes.


## Update (agent 2, same worktree, still uncommitted/staged; status: HANDOFF, hook not run)
Done: test_city_parcels GREEN (15/15; PARCEL + BUILDING digests pinned). Fixes: ring parcels no longer overlap on skewed blocks
(`_side_span`, `_inner_quad`, opposite-strip room cap, `ring_gap_m` in city_parcels config), building height recomputed after the retail
ground storey, test bug (`_special` used seed 1's blocks for every seed), assembled-frontage assert and parts-count assert matched to the rule.
'zone' crash fixed (b_street_run._clamp_slot read s["zone"] after `s = {}`: latent PG8a bug). Underground: S5 basements clamp to
[basement_min_levels, basement_max_levels] (a seated room always keeps its slab): test_city_underground GREEN (C3 frame cap holds now).
STILL RED: test_b_street_run (underground share 70.3 % vs 30-55 %; frontage buildings per run mean 4.1 vs 7.65 shipped / 10.8 RC3,
min 0, park fallbacks 2) and test_b_street_run_side (BASE_RUNS_SHA moved: not re-pinned, the runs moved with the city).
Cause (probe, seed 1): the lot grid is 60.6 m; blocks cover only 2417 lots, 1340 of them homed K_BUILDING; 3753 lots stay K_GROUND
(not inside any block: they are the road area of the real street graph, kind0 inside blocks only 86). The netrun run's frontage lots
(lot raster) are therefore often bare. This is not a data tweak: seating on frontage PARCELS (or a lot raster that follows the graph) is a rule change.
Not done: raid_compact_view re-run (0.393 vs 0.28 reported at handoff 1), schema smoke, validate, captures, known-red list.


## Update (agent 3, option a built; status: DONE pending captures)
Coordinator option a: the netrun street seats on S5 frontage parcels (`CityA2Builder._frontage_alias`, `frontage_reach_m` 90 in city_parcels.tres, `BCityMap._alias_at` read by `cell_index_at` only). Rules-only hash identical with parcels off / on / all three switches off (test_b_street_run_side RULES_SHA, BASE_RUNS_SHA re-pinned c66ead00; the old 23503b4a holds with all switches off). Underground share 54.1 % (band 30-55 kept), frontage buildings min 2 mean 6.2 (new asserts min > 0, mean >= 5). Green: test_b_street_run(+_side), test_city_underground, test_city_parcels, test_b_city_map, test_raid_compact, test_raid_layout_validator, test_art3_6w_raid_city, test_city_pg2, test_city_streets, test_city_scale_pg0; smoke PASS. RED: test_raid_compact_view target fill 0.393 vs 0.28 +- 0.04 (framing is art's, not retuned). Budget: prisms x4, lots_for 1.4 -> 7 s (over city_a2_budget_s 2.0). Captures: see the hand-back. Stale own process: godot PID 8428 (rules_probe.gd, started 14:38, kill denied).


## PG4p (agent, 2026-11-18): generation cost cut, frame work and captures NOT done (status: HANDOFF)
Done: output-identical speedups (ArtSeed cached derive + head_state chain, CityDraw.u inline, S5 packed scratch + lazy tower footprint, CityA2Terrain.lot_slopes memo, street-graph height memo, warp index loops), BCitySource / CityModel cache keys carry the pg switches, DECISIONS "PG4p". lots_for cold 5.9-6.8 s -> 3.6-4.2 s (loaded machine), all digests identical on seeds 1 / 7 / 11 (probe: D:/rc_tmp/port_b/pg4p/probe_full.gd: copy to tests/unit/test_zz_pg4p_probe.gd, needs the temporary PgProf class removed or stub; baseline digests in baseline_prof.log).
Left: (1) 2.0 s median still owed: S4+S5 per block on WorkerThreadPool, density field beside streets, tidy / _assign / kind raster index loops (see DECISIONS). (2) test_city_a2_sweep to completion on a quiet machine. (3) Frame ms at city map / district / street poses (tools/run_windowed.py, perf method of docs/TEST_SUITE.md) and merged-massing / MultiMesh LOD if over 16.7 ms; captures before/after into D:/rc_tmp/port_b/pg4p/. Note: never run gut_cmdln without `-gconfig=` (it runs the whole suite).

## PG4p2 (agent, 2026-11-18): threads refused, frame time + chunk contract done (status: HANDOFF)
Threaded S4 / S5 / field built and reverted: `exp` / `pow` differ in the last bit on any non-main thread (see DECISIONS "PG4p2"), which changed seed 2's parcels. Sweep median with threads 1.862 s (not shippable); unthreaded median 2.185 s (p95 2.50, slowest 2.67) vs 2.0 s. Frame ms at city / district / street all under 16.7 ms with the stack on; chunk contract in DECISIONS. Left: the 2.0 s budget needs a decision (main-thread-only generation, or one deterministic exp / pow for core city code), plus index loops in CityA2Streets.tidy / CityZoneMap._assign / the kind raster (about 0.3 s). Lab: `tools/city/city_lab.tscn -- --stack=0` for stack-off frame times.


## PG4q (agent, 2026-11-18): S5 fields to drawing, whole-building neon, wealth, taller towers, plate-parity gate
Done: see DECISIONS "PG4q" (census, neon on whole buildings, parcel street exposure + graph hotspots, `CityBuildingFields` + `bf_tex` + party walls, INSTANCE_CUSTOM table, `CityLookConfigData` + wealth, A-206 towers, `test_city_plate_parity`, 12 documented floors below 0.9 = designer questions). Probe / census helpers live in D:/rc_tmp/port_b/pg4q (census_probe.gd as a test, census_table.py). Left for art: slices 6 / 9 fill `city_look.tres` and key on the fields (RV5 overlay from `CityView3D.building_instances`).

## PG4s HANDOFF (2026-11-19)
Branch port-b/pg4-parcels, worktree agent-aa35f3350469e4296. Done: items 1, 2, 3 (sweep pass), 4, 8, B3 bisect (DECISIONS PG4s). Left:
- Item 6: census rows `buildings`, `built_cover` and the `rail_lots` probe (it reads `lots["corridor_kept"]`, not the A2 rails; use the rail polylines or `CityA2Corridors.lot_set`) in `scripts/city3d/city_plate_census.gd`; floor 0.9; report grain loss.
- Item 5: the 10 street-pose floors in `content/config/city/city_look.tres` (neon gates in config; mast / roof-screen eligibility on tower-class parts; street census square by equal built-lot count). Raise floors that pass; report the rest with the cause.
- test_b3_raid_map_route: a seating fix for the stack's frontage is the coordinator's call.
The QUICK commit hook runs the whole test_city_a2_sweep (about 17 min).
