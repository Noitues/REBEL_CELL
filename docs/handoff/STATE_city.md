# STATE — city (RIV1) — 2026-11-24

Branch port-b/riv1. Items 1-5 done; see DECISIONS "RIV1".
Cause (item 1): the water mesh and quay already cover the raster width (every river lot centre is under a water quad, quay within 0.5 lot of the
raster edge, tested seeds 1/3/7). The thin look came from CityTerrainColor tinting ground within 1 lot of a river seabed blue; skipped with
terrain.river_bed. No new ribbon mesh was needed: the per-lot river quads are the ribbon (corners on the bank heights).
Open: the park / building setback beside the river (not owned here) is unchanged: buildings are not always flush to the quay.
Sheet: D:/rc_tmp/port_b/riv1/riv1_sheet.png
