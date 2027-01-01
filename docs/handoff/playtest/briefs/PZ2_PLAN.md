# PZ2 plan: the netrun as the real 3D city street at netrun polish (2026-11-28, head bea11f823)

Designer ruling: DECISIONS "2026-11-28 Designer review of the PZ1 zoom and the NB1W notebook sheet" item 1. Read-only plan (Plan agent).

## 1. Diorama vs city today
- Plate = N3D stage: 4 SubViewports (sky, under, street, rooms), each its own world, environment and key light, composited as a 2D
  picture `_stage_tex` (b_street_view.gd:606-613, netrun_layer_stack.gd:3-9,64-72). The city under it is a separate CityView3D.
- Diorama geometry: NetrunModuleKit Node3D per part in stage metres; real-depth facades with per-bay cell plan, shop fronts, shutters,
  blade signs, cables, AC units, graffiti, puddles, clutter (netrun_module_kit.gd:245, :356, :466, :520). Its buildings are NOT the
  city's: NetrunKitInput spreads frontage evenly (netrun_kit_input.gd:104), invents host buildings for rooms (:133), closes lots (:148).
- City: unit-prism MultiMesh in BU with shader windows (city_mesh_kit.gd:1-12, city_view_3d.gd:4063); close dress = flat quads within
  zl_radius_bu 150 (city_zoom_layers.gd:72). 1 BU = 1.667 m (fr_m_per_bu, city_config.gd:3527).
- Lighting: diorama per layer tonemap / exposure / glow / SSAO / fog / shadowed key + room lights (netrun_diorama.gd:94-113,188-221);
  city one environment, ambient off, linear tonemap, glow off, sun only (city_view_3d.gd:1880-1897).
- LOD: city by ortho and zoom bands (city_lod.gd:72; city_config.gd:1599; band_lock city_view_3d.gd:91; PZ1 lock :68); diorama none.
- Camera: diorama ortho 6 deg tilt near elevation (netrun_diorama.gd:180); parked city plate_cam 23.8 deg pitch, 61.9 deg fov
  (b_street_stage.gd:343).
- Why the plate looks better: dense metre-scale detail, per-layer exposure, SSAO, glow, ink, flattering camera, one street of content.

## 2. Options
- (a) Transplant the kit onto the real lot (one world): build street + rooms + under as a Node3D child of StreetCity through a pure frame
  (stage metres -> world BU at the run's first lot); slice fed from the real frontage prisms (BStreetRooms.front_edge b_street_rooms.gd:238)
  and rooms (street_run / room_lot b_city_map.gd:721,880; plate_room / under_slot b_street_stage.gd:1513,1465); hide replaced prisms with a
  set_prism_w bit (city_view_3d.gd:3618). ~8 slices. Risks: one-world look, node count, PNB1 order on real storeys. Perf: removes 4 viewports
  and the ~740 ms plate build at landing; adds baked kit nodes.
- (b) Raise the city's close LOD everywhere first: instanced cell_plan / dress / clutter for ~15-19k buildings. 4-6 weeks before any
  netrun change; chunk build time, memory, map-look regressions.
- (c) Hybrid (RECOMMENDED): (a) on the netrun lot now; the facade generator split into a pure dress plan so (b) later reuses it for any street.
- Breaks under (a)/(c): test_netrun_n3d_flag, test_pcn1_jack (ARRIVE / DEPART), test_pz1_zoom (look snap retired), test_netrun_n3d_marks
  (projection), test_netrun_diorama_bridge (keep old path for labs), plate-match / plate-parity captures (re-pin). Game-state goldens
  unaffected (view only). PCN1: pulse + K_EXIT stay; plate dissolve / undissolve go; SEAL = walls closing. PNB1 non-crossing must hold on
  real lots. PLU1: lane_clip unchanged; room life rides in kit rooms; NR5 rebuilt through materials.

## 3. Wall dissolve, pen, stickers
- The cut exists: up to 16 room boxes to city materials (street_room_cut.gdshaderinc:9-24; CityStreetRooms city_street_rooms.gd:78,564),
  `open` dithers walls; CityZoomWallCut animates without rebuild (city_zoom_wall_cut.gd:38,91). PNB1 streets reach ~25 rooms: SRC_MAX 32 or
  a data texture.
- Kit facades: facade(b, open) leaves room holes; each room gets a wall-plug mesh dissolving through one shared material with an instance
  uniform `open` (bit cells, cyan burning edge; one material per the PLU1 lesson).
- Order: park -> walls dissolve start to boss, staggered -> underground opens through src_pl (b_street_stage.gd:1161) -> pen -> stickers.
- Pen / stickers: NetrunN3dMarks stays a 2D overlay fed by Camera3D.unproject_position of world points (replaces netrun_layer_stack.gd:273);
  room rects = projected front-face corners (b_street_rooms.gd:324); the same projection drives hover / click.

## 4. Every street polished
- ~100-300 buildings within 150 BU at STREET / CLOSE; kit facades instanced per part kind per chunk, planned on a worker, cached per prism
  key; budget map_steady / street_idle within base + 10 %. Elsewhere: lit windows, no interiors.
- Staged: netrun lot (S0-S8) -> dress plan as data + instanced dresser at band >= STREET (S9-S11) -> free-camera random-street sweep (S12).

## 5. Slices (2-3 h, one agent at a time, flag zr_pz2_on off until S8)
- S0 Frame + baseline: NetrunLotFrame (metres -> world); round-trip test; room centres within 0.1 m; side-by-side capture.
- S1 Real-frontage slice: NetrunLotSlice.from_run from prisms + plate_room / under_slot; reuse bridge dress / strata / lane passes;
  all rooms inside; leg_violations empty; PNB1 order; PLU1 census; 240 seeds.
- S2 Lot in the world: CityNetrunLot under the frame; frontage prisms hidden by bit; silhouette diff <= 2 px.
- S3 Bake + perf: merge kit meshes per material on a worker at jack start; shadow / light caps; perf probe within base + 10 %.
- S4 One-world look: NETRUN-band environment (glow, SSAO, exposure) eased over the dive end; room light / emission gain; ink pass;
  rc-port-check vs the plate; frame_continuity 0 FAIL.
- S5 Under grade in world: strata, sewer, gallery, shafts; ground cut via src_pl; PLU1 tests.
- S6 Wall dissolve: SRC_MAX 32 / data texture; wall plugs; staggered open; ARRIVE = walls, DEPART = seal; pcn1 beats re-pinned.
- S7 Pen + stickers on 3D rooms: camera projector into NetrunN3dMarks; pen stops at outlines (NB1W 2.1); hit tests.
- S8 Default on: zr_pz2_on true; N3D stage skipped on the game street; look snap retired; full suite, perf, continuity both ways.
- S9-S12 any street: dress plan data; instanced dresser per chunk ring; band fade + worker cache; free-camera sweep vs the netrun lot.

Open for the designer: the parked camera: the plate's ortho near-elevation, or a long-lens perspective (~15-20 deg fov, 8-12 deg
pitch) that ends the dive with no projection change (plan assumes the long lens).
