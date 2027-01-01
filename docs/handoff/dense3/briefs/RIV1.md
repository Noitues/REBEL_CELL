# RIV1 — rivers drawn at full width (designer 2026-11-23: "1")

Ruling (DECISIONS 2026-11-23 "Rivers drawn at full width"): after COV2's river bed the river reads as a thin channel inside
its wider raster footprint (sheet: D:/rc_tmp/port_b/cov1/river_sheet.png). Target: water covers every river raster lot
(CityA2Raster.is_river), banks level, quay wall at the raster edge, buildings up to the quay. No canyon, no exposed bed
strip, no gap between water and quay. Bridges span the full width. Bay / sea unchanged.

Items
1. Find why the drawn water is narrower than the raster (city_water.gd _field_quads / river_y_of, the quay chain offset
   river_out_bu / river_chaikin, CityA2Terrain.river_bed, the seabed kit, terrain color). Write the cause in STATE_city.md.
2. A ribbon water mesh: one surface per river reach over all its raster lots at the bed level (river_y_of), edges on
   the smoothed quay chain so water meets the wall. Numbers in CityConfig "Water" group (no magic numbers).
3. Bridges and decks over the river reach bank to bank (check seed 1, 3, 7).
4. Test (rule-bearing): every river raster lot centre is under water mesh; water edge to quay chain distance <= a config
   tolerance; seed 1 / 3 / 7. Add to tests/test_manifest.json.
5. Before/after capture sheet of the river on seeds 1 and 7 (map camera + a low street view where the river crosses),
   D:/rc_tmp/port_b/riv1/riv1_sheet.png, labelled.

Done when: the test passes, test_city_river_bed / test_city_coverage / test_city_parcels / test_city_streets /
test_city_pg2 green (re-pin a digest only when the river mesh is the cause, say so), the sheet exists, committed on
your branch with the hook green.
Stop when: 2 h or 120k context -> HANDOFF with what is left in STATE_city.md.
