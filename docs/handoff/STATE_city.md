# STATE — city (COV2) — 2026-11-23 23:00

| | |
|---|---|
| Session | COV2 rules agent (previous: COV1) |
| Branch / commit | port-b/cov1 @ e40d37720, ALL WORK STAGED, not committed (pushed: no) |
| Context at handoff | ~60 % of the window |
| Reason | context threshold; the precommit could not go green (see Checks) |

## Current goal
COV1 brief (coverage-first city) + COV2 items; designer item (via coordinator) first: "Something is broken with the river and
terrain height mapping associated with it" -> river in a bed under level banks.

## Done (staged; DECISIONS "COV1 ...", "COV2: coverage-first city, the reds fixed or rewritten", "COV2: the river runs in a bed")
- Coverage 0 unexplained on seeds 1/2/3/7 (built 10430 / 10317 / 10500 / 10274), before the river-bed change.
- Raid legality: BCityMap._stretch_mid odd-board clamp (test_b_city_map green).
- Capsule test pinned 0 (CityParcels.segs_cross replaces Geometry2D.segment_intersects_segment false hits).
- Wall route: Site lots the corridor clears stay cleared; wall_clash tests the footprint polygon.
- Rewritten to the ruling: open_lots, lawn_ground, layout_p1, city_a2, scale_pg5, streets, pg2 (density + switch-off re-pinned).
- River bed: `city_a2_river_bed` (CityA2Raster.sea_depth, CityA2Terrain.river_bed, CityWater.river_y_of + walls/quay, CityMeshKit
  ground skip + bridge deck, CityMotionSite.deck_on_ground, CitySeabedKit river corners); test tests/unit/test_city_river_bed.gd
  (in the manifest, NOT RUN YET); schema smoke line added. Sheets: D:/rc_tmp/port_b/cov1/cov1_sheet.png (after = before the river
  fix) and D:/rc_tmp/port_b/cov1/river_sheet.png (river before | after, title + wide).

## Checks
- import ok; parse / smoke / validate / import_b green in `check.py commit --pre` (before the river change).
- The 13 named scripts were green before the river change (run_tests --select): coverage, b_city_map, layout_p1, open_lots,
  lawn_ground, a2, scale_pg5, streets, pg2, parcels, plate_parity, sol_layout, scale_pg0.
- `check.py pre` (--base main) selects the whole branch (main is far behind): also red test_city_open_underground (open lots gone
  by ruling: rewrite), test_b_street_run_side (digest), test_city_neon_kit placement/avenue strips (red on the COV1 tree too,
  not COV2). Killed before the end.

## Open items (next)
1. Run `python tools/run_tests.py -j 4 --no-isolate --select test_city_river_bed.gd --select test_city_pg2.gd --select test_city_parcels.gd
   --select test_city_coverage.gd --select test_city_plate_parity.gd --select test_b_city_map.gd --select test_city_a2.gd
   --select test_city_layout_p1.gd --select test_city_motion.gd --select test_city_water_look.gd --select test_city_lamp_plan.gd`:
   the river bed changes terrain heights near rivers, so pg2 TODAY_GOLDEN (switch-off city) and other digests may move: confirm the
   assertion, re-pin with a DECISIONS line. Coverage tally again (`tools/city/city_coverage_tally.tscn`).
2. Rewrite test_city_open_underground to the ruling (no open lots), re-pin test_b_street_run_side if only the digest moved.
3. Commit (QUICK=1 TEMP=TMP=D:/rc_tmp/tmp; message draft D:/rc_tmp/port_b/cov2/msg.txt + the river bed).
4. Rivers at true width (ribbon water mesh + parcel clip by channel): awaits the designer on river_sheet.png.
