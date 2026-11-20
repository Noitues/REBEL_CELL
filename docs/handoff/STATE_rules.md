# STATE rules: PG6 dense lots (HANDOFF at 60 % context, 2026-11-19)

Branch `port-b/pg6` (worktree agent-a6fd91bc93861df27), base port-campaign-b 7b2f0f5c4. Brief D:/rc_tmp/port_b/briefs/PG6_dense_lots.md.

## Done (committed)
- Census before / after vs the plate: D:/rc_tmp/port_b/pg6/census.md (probe tools/pg6_probe/test_zz_pg6_census.gd, runner
  D:/rc_tmp/port_b/pg6/census.sh <tag> <seeds> [png dir]; plate D:/rc_tmp/port_b/pg6/py/plate_open.py). Target 0.02 (plate 1.8-2.3 %).
- Fill: `CityA2Builder._fill_open` (bare block ground inside the outer ring -> K_GROUND before S4) and `_settle_open` (after S5: open
  block ground inside the ring past `open_lot_share` x land takes a whole-lot `_extrusions` building; the rest are dressed; park ->
  K_PARK). `CityStreets.block_cell`, `RngStreams.CITY_OPEN_LOTS_STREAM`, `CityZonesConfigData.open_fill / open_lot_share /
  open_lot_weights` (city_zones.tres: on, 0.02, park .35 parking .30 plaza .20 monument .15), smoke check in `_pg2_city_configs`.
- View: `CityOpenLotKit` (scripts/city3d/city_open_lot_kit.gd) draws parking / plaza+fountain / monument (obelisk) placeholders from
  `lots_for(...)["open_lots"]`, wired in CityView3D._build_park_dress ("OpenLots" node); dressed lots skip the apron lawn.
- Tests: tests/unit/test_city_open_lots.gd (manifest fast), A-213 guard test_co2_cohesion.test_open_lot_props_have_no_people.
- tools/city/city_lab.gd `--seed=<n>`. DECISIONS "PG6" entry appended.
- Dropped: a court-fill ring in S4 (+7000 buildings, parcel overlaps). city_parcels.gd is unchanged.

## Measured
- Netrun rules-only hash (test_rules_only_hash_is_the_pre_pg4_one): HOLDS (passed with PG6 on).
- S5 buildings seed 1: 15482 -> 16145 (ring-only fill). Ring after: bare 0, dropped 0, dressed 4.3-4.6 % of ring lots (2.1-2.3 % of all).
- Base sweep (fill off == base, under load, other agents' gut + a windowed run): test_city_a2_sweep median 2.168 s, p95 3.533 s:
  the BASE is over 2.0 under load (coordinator: judge PG6 by its delta).

## Left (in order)
1. Run: `python tools/run_tests.py --select test_city_open_lots --select test_co2_cohesion --select test_b_street_run_side
   --select test_city_parcels --select test_city_scale_pg5 --select test_city_plate_parity --select test_city_pg2 --select
   test_city_thread_determinism --select test_city_underground_seat --select test_city_building_fields --select test_b_city_map
   --select test_raid_golden --select test_b_city_underground --select test_b3_raid_map_route -j 1` (TEMP=TMP=D:/rc_tmp/tmp).
   Expected re-pin: test_b_street_run_side BASE_RUNS_SHA (NS1 pref 0 runs depend on the buildings; was 11478840..., with the
   earlier non-ring fill 49929454...: re-read the new one). test_city_parcels digests do not move (CityParcels.make takes no keep there);
   its earlier failures were ORDER-DEPENDENT (pass alone). Re-check scale_pg5's building band at the ring-only fill.
   Raid: test_b_city_map / test_raid_golden must not move; if they do, say why (open-kind LAWN -> PARK on park-dressed lots).
2. Sweep after (same load as base if possible) + `city_lab --perf=5 --states=solace:city` through tools/run_windowed.py (< 16.7 ms).
3. Captures: `bash D:/rc_tmp/port_b/pg6/shots.sh after` (before is in D:/rc_tmp/port_b/pg6/cap/before_s1, before_s2), plus crops of
   one parking / plaza / monument / park lot (find lots in lots_for(...)["open_lots"], frame with city_lab --shift / --zoom).
   Check the prop faces' winding visually (CityOpenLotKit._faces).
4. Hand back per the brief (sha, census, types/share, hash/raid/digests, budgets, captures, art list, check result).

## Art dressing list
parking (asphalt slab, bay stripes, pay kiosk), plaza with fountain (paving, basin, water, column), monument (paving, plinth, obelisk;
object forms only, A-213), and the K_PARK open lots (CityParkKit lawn and trees).
