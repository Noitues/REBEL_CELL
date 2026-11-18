# REBEL_CELL city generator: review and redesign

**Status:** proposal for the coordinator and the designer. Procgen architect, 2026-11-18. Read-only review of
`origin/port-campaign-b` at `a4c93bdc4` (no Godot run; every claim below names the file and function it comes from).
Inputs also read: `D:/rc_tmp/critic/world/FACADE_RULES.md` (B1-B6), `ALT_BRIEF.md`, the picked looks (`alts/city/alt_C3.png`,
`world/r1/city_02_site_hover.png`, `alts/netrun_E/alt_E3_overview.png`, `alt_E3_close.png`, `golden_plates/street_overview.png`,
`alts/raid/alt_B5.png`), the in-game netrun capture `world/r1/netrun_02_landing.png`, and MAILBOX A-184 to A-188.

The user's direction, restated as the pipeline this document builds:

```
 city template (corp zones, districts, land use)        <- exists: content/city/city_A2.json
   -> street grid (arterial + local, block sizes per district)
   -> density / height heatmap per area (the "hotmap")
   -> parcels and lots inside each block
   -> buildings sized and typed to MEET the heatmap averages (a distribution, not uniform)
   -> on zoom: each building generated as one UNIT from its footprint, cross-section and height:
      massing -> floors -> bays -> windows -> ground floor -> details (AC, signs, ads, holos, escapes, roof plant)
```

---

## 1. Review: how the generator works today

### 1.1 The stage map (what exists, in order)

| # | Stage | Code | Output (data) | Seeded by |
|---|---|---|---|---|
| 0 | City template | `content/city/city_A2.json` (vendored from art-pass `city_planner`), read by `CityPlanA2` (`scripts/city3d/city_plan_a2.gd`) | 7 districts (polygons, HQ positions), 26 neighbourhoods (`kind`: industrial, informal, suburb, rail_grid...), 53 roads (class ring/motorway/truck/arterial/collector, width_m), 12 rails, 45 stations, parks, port, undercity tunnels, hills, coast. **All in real metres, 20 km across.** | none (fixed) |
| 1 | Raster | `CityA2Raster.make` (`city_a2_raster.gd`) | Per lot: water (sea/river), district, territory + runner-up + border share, A2 road rank, park, shore depth, neighbourhood kind. `city_rect` = 165 x 165 lots (`city_config.tres`), `city_a2_metres_per_lot = 121.212`. | none |
| 2 | Terrain | `CityA2Terrain.make` (`city_a2_terrain.gd`) | Fine (per lot) and coarse heightfields in BU: A2 Gaussian hills x `city_a2_hill_exag`, foothills and mountains past the ring from value-noise lattices, beach, cliff, relief. | `CITY_TERRAIN_STREAM` of a fixed config seed (not the campaign) |
| 3 | Plan | `CityA2Builder.make_plan` (`city_a2_builder.gd:85`) | HQ rect per corp near its A2 HQ (`_place_hq`), Site heading and mirror per corp (`_aim`), Site lots. | `CITY_LAYOUT_STREAM` of the city seed |
| 4 | Lots / streets / buildings | `CityA2Builder.lots_for` -> `_subdivide` (`city_a2_builder.gd:336-724`) | `kind` per lot (ground / street / plaza / building / water / park / bare), street records, `cells` (1 or 2 lots) each with 1-5 `extrusions` (base poly, z0, h, taper, ink, terr, key). | `CITY_BLOCKS_STREAM`, one sequential RNG across the whole rect in row order, plus lot hashes (`CityMeshKit.hash01` with salts) |
| 4a | Local grid | `_axis_lines` (`:156`) | Two 1-D line sets: arterial lines every 8-12 lots (`city_a2_arterial_lots`), local lines every 4-6 lots (`city_a2_local_period`), drifting +-1. Every A2 district border is also a street. | blocks stream |
| 4b | Open land | `_bare`, `_keep`, corridors (`CityA2Corridors`), coast setback, waterfront band, apron, prune | lots that stay unbuilt | hashes + terrain jitter |
| 4c | Street hygiene | `CityA2Streets.tidy` (`city_a2_streets.gd`) | dead ends pruned, islands joined, a street to every Site | deterministic sweeps |
| 4d | Heights | `_extrusions` (`:926-1019`) with `_height_kind` (`:894`) | h = curve(u, range[kind], pow[kind]) x edge/park/water step-down x core falloff x HQ rise x spike x dwindle, then a setback tower over 18 BU, or 4 quarter-lot buildings (85 % of eligible lots) | u = lerp(value-noise(8-lot block), rng, 0.2); spikes, sinks, low breaks by lot hash |
| 4e | Low-rise steering | `_steer_low_rise` (`:745`) | post-edits heights so 3-4 % of core cells are "low" | hash order |
| 5 | Model | `CityLayoutRecorder.record` -> `CityModel.add_recording` / `prism_of` (`city_model.gd`) | world prisms: poly (BU), y0, h, taper, ink, terr, key, building id, chunk | none |
| 6 | Shape | `CityShapeKit.pick` (`city_shape_kit.gd`) | per prism a mesh family: plain / setback / L / T / chamfer / round / cylinder / podium / slant / hex / oct + roof feature, inside the lot square | hash of prism key, weights per territory |
| 7 | Render | `CityView3D._build_chunk` (`city_view_3d.gd:2373`), `CityMeshKit.instance_buffer`, `NetrunFgrid` | MultiMesh per family per 24-lot chunk; 20 floats per instance (transform, colour + territory/art kind, taper, trim ink, seed, crest + occlusion bits) | - |
| 8 | Facade | `shaders/city/city_building.gdshader:560-700`, `zr_facade.gdshaderinc` | the whole window grid per fragment: pitch 1.6 x 1.9 BU, first row 1.6 BU, start 0.7 BU from the corner; lit / colour / brightness / kind / jitter / offsets per pane by `hash1` | shader hashes of (pane index, seed) |
| 9 | Dressing | `CityRoofProps`, `CityStreetPlan` + `CityZoomDress`, `city_neon`, `DressFrontage`, `StreetDressing`, `CityStreetRooms.show_shops / show_roofs / show_section` | roof props, storefront band, signs, holo boards, netrun shop band and roofs, the underground section | each kit its own hash salt (5050, 9800-9862) or `hash01(class, bid)` |
| 10 | Consumers | `BCitySource.city` -> `BCityMap` (core), `RaidCityCut`, `BStreetRooms` / `BStreetStage`, `CityNetrunPlate`, `CityZoomTo` | raid layouts, netrun streets, room boxes | none (derived) |

### 1.2 Where the scale is set (and why it is three scales)

| Constant | Value | Meaning |
|---|---|---|
| `city_a2_metres_per_lot` (campaign_config) | 121.212 m | one raster lot of the A2 plan |
| `CityConfig.lot_bu` | 6 BU | one lot in world units |
| `CityConfig.zr_floor_bu`, `BCityConfigData.storey_bu`, `NetrunArtUnits.floor_bu()` | 1.8 BU | one storey (3 m) |
| `CityConfig.height_px_bu` | 0.16571 | legacy "height px" -> BU (`lots_for` is handed `1 / height_px_bu` so heights come out in BU) |
| shader `window_pitch`, `window_first` | 1.6 x 1.9 BU, 1.6 BU | the window lattice, the same on every building |
| `city_a2_heights` | corp 10-34 BU, orbital 16-42, sprawl 2.2-9, informal 1.5-5 | building height ranges |
| `zr_eye_bu` (street camera) | 4 m-ish in BU | human scale |

So **1 BU = 1.667 m at facade and street scale** (storey 3 m, eye 4 m, seawall 2.4 BU = 4 m) but **one lot is 121 m in the
plan and 6 BU = 10 m in the world.** The plan is drawn at 1:12. The consequences are visible in `city_02_site_hover.png`:

- every 121 m block of the plan is one 10 m building (or four 4 m buildings, `city_a2_sub_share = 0.85`), so a 34 BU
  corp tower is 57 m tall on a 10 m lot (slenderness 6:1; real towers are 25-45 m wide), and the map reads as a forest of needles;
- A2 motorways and rings, 40-60 m wide in the plan, are one street lot wide, so a motorway and an alley are the same 10 m;
- districts named for a 20 km city are 300 m across; the hills are 12x flatter than the plan says
  (`hill_height_scale` 247 m -> 12 BU = 20 m);
- at street scale the frontage is a row of 10 m townhouses, which is fine for an old core and wrong for every other district.

There is no single `metres_per_bu` anywhere; FACADE_RULES A0 introduces one (1.667) for facades only.

### 1.3 What is random, and at what granularity

| Granularity | Decided by | What |
|---|---|---|
| per city | plan stream | HQ spots, Site headings |
| per axis line | blocks stream (sequential) | arterial cell widths, local period and phase |
| per lot, sequential rng | blocks stream | merge with neighbour (10 %), height draw u (20 % weight), taper, ink, quarter split and the four quarter heights, street ink and corp-ink share |
| per lot, hash | `hash01(salt, i, j)` | spike (6 %, x1.9), sink (drowned quarter), low break (1.5 %), sprawl thinning, low-rise steering order, shape kit kind and rotation, roof props (AC 0-2, tank 18 %, antenna 45 %, billboard 16 %) |
| per building, shader | `hash1(seed, ...)` | lit share, 3-floor hot bands, skipped columns, mechanical band period, corner neon, sign presence and word |
| per pane, shader | `hash1(pane index, seed)` | lit, one of 6 colours, brightness, one of 8 kinds (glass, warm, teal, white, AC, louvre, blinds, wall), +-15 % size jitter, per-column and per-band offsets ("NA-23c bay rhythm") |

Nothing on the CPU knows a building's floors, bays, type, front, party walls or basements. The shader invents all of it per
fragment from a lattice that starts 0.7 BU from every corner with the same pitch on every building in the city.

### 1.4 Why the city does not read as real (evidence)

1. **No parcel stage.** `lots_for` goes straight from lot kind to one building per lot (`_subdivide:651-715`). Real blocks hold
   5-30 parcels of unequal frontage; a block with one building is a superblock, and a city of superblocks reads as a model.
   The quarter-lot split (`:987-1009`) is a patch for grain that makes 4 m buildings.
2. **No building type.** Prisms carry `h, poly, taper, terr, key, ink` (`CityModel.prism_of`). Every downstream rule
   (windows, roof props, shops) is a hash on the key, so a tenement, an office slab and a warehouse get the same facade and the
   same 18 % chance of a water tank. FACADE_RULES A1 has to guess the type back from height and footprint.
3. **No explicit height field.** The heatmap the user describes exists only as a per-building multiplier chain
   (`_extrusions`: range x block noise x falloff x step-down x rise x spike, then `_steer_low_rise` edits it afterwards). It is
   never materialised, never smoothed as a field, never budgeted (no floor-area target per block), so every lot draws its own
   height and no block has a tall-and-low mix on purpose; the "spike" hash supplies the only variance.
4. **Streets are lots, not rights of way.** A street is a whole raster lot of kind `K_STREET` (`:414`), so street width = lot
   width always, kerbs and sidewalks are dressing (`CityZoomDress`), and road class only sets traffic. Block size = the lot
   period (4-6 lots); it does not change by district type except through the global drift.
5. **The window grid is random per pane and the same on every building** (`city_building.gdshader:573-640`, `zr_facade`):
   no piers, no bays, no floor height per type, a 0.7 BU start that puts a half window at a corner, a mechanical band whose
   period is not a multiple of the storey (`zr_mech` 11-15 BU vs 1.8 BU floors), AC units and louvres in random panes. This is
   exactly the user's "chaotic windows" (A-186 item 2); FACADE_RULES' table says the same.
6. **Details are separate kits with separate rules** (`CityRoofProps` by hash, `CityStreetPlan` by other hashes,
   `CityStreetRooms.show_roofs` its own tank and hut, `DressFrontage` by `hash01(class, bid)`), so the map, the raid city and
   the netrun street disagree about the same roof, and nothing sits on the structural grid (A-186 item 10).
7. **The seed is fragile.** One sequential `RandomNumberGenerator` runs the whole subdivision in row order (`_subdivide:377`),
   so adding a rule that draws once shifts every building after it. The hashes were added to dodge this; the result is two
   randomness systems in one function.
8. **No underground.** The plan has an undercity polygon and tunnels (`CityPlanA2.undercity_tunnels`) but the generator keeps
   nothing below grade; `BStreetStage.section_of` and `CityStreetRooms.show_section` draw a fixed two-tier gallery that the user
   called "a raised embankment with stairs" (A-186 item 1), and `BCityMap` puts underground rooms under open lots at a config
   depth (`underground_depth_bu = 9`) with no basement, sewer or tunnel to be in.
9. **Massing is one lot square with a cosmetic shape.** `CityShapeKit` picks L / T / cylinder / podium inside the lot square by
   hash, independent of the lot's frontage, neighbours or type; a podium tower can be a 4 m quarter lot.
10. **Rules and tuning are mixed.** `city_config.gd` is 194 KB of exports; `_subdivide` is 390 lines of ordered special cases
    (round 35, 41, 42, 43, L5, P0, P1...) each keyed on the one before. There is no stage boundary a test can hold.

What is **good and stays**: the A2 template and its reader (real metres, real classes, stations, parks, undercity); the
raster and terrain (seed-independent, cached, pure); street hygiene (`CityA2Streets`: dead ends, islands, a street to every
Site); corridors; the chunked MultiMesh renderer with far LOD; the zoom bands (`CityZoomRules`); `ArtSeed.derive` and
`RngStreams.make_stream`; the room kit and the cut shader; `BCityMap` as a pure consumer of plain city data.

---

## 2. The redesign: pipeline

Conventions for every stage below:

- **Pure core.** Each stage is a `RefCounted` class under `scripts/core/city/` with one static `make(inputs, cfg, seed) ->
  Data` and plain-data outputs (PackedArrays and Dictionaries), no Node, no Resource writes. `scripts/city3d/` only draws.
- **One metre.** `CityScaleConfig.m_per_bu` (1.667, from the 3 m storey = 1.8 BU) is the only metre-to-BU number. Every
  other size in this document is written in metres and lives in config in metres; code converts once. `lot_bu` is derived,
  never set (see 2.0).
- **Seeds.** One named stream per stage (`RngStreams.CITY_*_STREAM`), and inside a stage every entity (district, block,
  parcel, building, face) gets a sub-seed `ArtSeed.derive(city_seed, "<stage>", [ids...])` and its own local rng. No stage
  reads another stage's stream; no result depends on iteration order; chunks can build in parallel.
- **Ties** by id: district id, then block id (row-major), then parcel index along the block perimeter clockwise from the
  north-west corner, then face index, then bay index.
- **Tests.** Each stage ships a determinism digest test (same seed -> same SHA of the output), an invariant test
  (the rules below), a tie-break test (two equal candidates pick the lower id), the "no bare randi" scan, and where a view
  mirrors a rule (shader or kit) a CPU twin equality test.
- **Config.** One resource per stage in `content/config/city/` (`city_scale.tres`, `city_streets.tres`, `city_density.tres`,
  `city_parcels.tres`, `city_buildings.tres`, `city_facade.tres`, `city_details.tres`, `city_underground.tres`), each a small
  `scripts/data/*_config_data.gd` schema. The 190 `city_a2_*` fields of `campaign_config.tres` move or retire (section 6).

```
  A2 template ---> S1 zones ---> S2 streets ---> S3 density ---> S4 parcels ---> S5 buildings ---> S6 unit ---> S7 details
  (fixed)          (seeded)      & blocks        heatmap          & lots          (massing,type)   (facade)      (props)
                                                                                                   |
  terrain (fixed) ------------------------------------------------------------- S8 underground ---'
```

### 2.0 Scale (the decision everything else needs)

The lot raster cell becomes a **block**, not a building. Its size in the plan stays what the A2 plan already is (about
120 m, a Barcelona / Manhattan-short-side block) or the plan is read at 1:2 (60 m blocks, Portland / Tokyo grain; the user's
picked looks are dense Asian-style streets, which favours the smaller block). Either way the world size follows the metre:

| Option | block (plan) | block (world) | city (165 blocks) | note |
|---|---|---|---|---|
| A: full A2 metre | 121 m | 72.7 BU | 12,000 BU (20 km) | true to the plan; biggest world; sprawl mostly far LOD |
| **B: plan at 1:2 (recommended)** | 60.6 m | 36.4 BU | 6,000 BU (10 km) | fine grain of the picked looks; road widths stay real (widths are not scaled); hill heights scaled with the plan so slopes keep |
| C: keep 6 BU lots, shrink the storey to 0.15 BU | 121 m | 6 BU | 1,000 BU | keeps today's camera tuning; every street-scale asset (rooms, kits, dressing, eye height) is 12x too big and must be rebuilt; rejected |

`CityScaleConfig`: `m_per_bu = 1.667`, `plan_scale = 0.5`, `block_m = 60.6` (A2 lot x plan_scale), `lot_bu := block_m /
m_per_bu`. Everything that is already in human metres (storeys, eye, seawall 4 m, pier lamps, room boxes, rails) is untouched;
everything in "lots" scales with `lot_bu` automatically (terrain, water, land, chunks, markers); the hard BU constants tuned to
a 6 BU lot are a finite list to retune (camera orthos and zoom band edges in `CityConfig`, `hq_tier_bu`, chunk count, far-LOD
snap, water ripple, `city_a2_setback_from` and the height tables, which become metres).

Instance budget check for B: about 12k land blocks x 6-14 parcels = 90-160k buildings. Today's model is about 27k cells x up
to 5 extrusions (`sub_share 0.85`) = 80-120k prisms, so the same order; far blocks draw as one merged mass (section 3).

### 2.1 S1. Zones: corp territories, districts and land use

**Inputs.** `CityPlanA2` (districts, neighbourhoods, roads, rails, stations, parks, industry, port, airport, informal
housing, markets, plazas, cemeteries, undercity), `CityA2Raster`, `CityA2Terrain`, the corp ids, the city seed.

**Outputs.** `ZoneMap`: per raster cell (block candidate) `territory` (corp or none), `district`, **`land_use`** (one of
`cbd`, `commercial`, `mixed`, `residential_mid`, `residential_low`, `informal`, `industrial`, `port`, `civic`, `park`,
`water`, `transport`), `use_mix` (shares of residential / office / retail / industrial floor area the block should hold),
`transit` (walk distance in m to the nearest station), `d_centre` (m to the old-city centre), `d_hq` (m to the nearest corp
HQ), the HQ rects and Site lots as today.

**Rules.**
- Land use from the template first (A2 `industry`, `port`, `airport`, `informal_housing`, `parks`, `plazas`, `cemeteries`,
  neighbourhood `kind`), then by distance: within 600 m of the old-city centre or a corp HQ -> `cbd`; along an arterial
  within one block -> `commercial` frontage on that face; within 500 m (a 6-minute walk) of a rail / metro station ->
  `mixed`; else residential by district kind; past the outer ring the residential grades to `residential_low` and open land.
- Use mix per land use (floor-area shares, config): `cbd` office 0.65 / retail 0.10 / residential 0.25; `commercial` 0.35 /
  0.25 / 0.40; `mixed` 0.20 / 0.15 / 0.65; `residential_mid` 0.03 / 0.07 / 0.90; `informal` 0 / 0.10 / 0.90; `industrial`
  0.10 / 0 / 0 / industrial 0.90; `port` industrial 1.0.
- Corp identity sits on top of land use: a corp territory keeps its land use but takes the corp's `tower_bias`, palette,
  sign family and HQ precinct rules (a 2-3 block HQ precinct of `cbd` with plaza frontage; Solace's lawn and plinth as today).
- Seeded choices: the HQ spot jitter and the Site headings (today's `make_plan`), nothing else.

**Config.** `city_zones.tres`: the distance thresholds (`cbd_r_m 600`, `station_r_m 500`, `arterial_depth_blocks 1`),
the use-mix table, the territory -> corp map (today's `city_a2_territories`).

**Stream.** `CITY_LAYOUT_STREAM`, kept under its name and with today's draw order (`derive_seed` hashes the name, so a
rename would move every HQ spot); the land-use and distance fields draw nothing.

**Tests.** Every corp has an HQ precinct in its own territory; land-use raster is a pure function of the template (digest);
a station cell is `mixed` or denser; the port polygon is `port`.

### 2.2 S2. Streets and blocks

**Inputs.** `ZoneMap`, A2 roads (class, width_m, polylines), rails, terrain slope, water.

**Outputs.** `StreetGraph`: nodes (intersections, world m), edges with `class` (motorway, arterial, collector, local, lane,
service), `row_m` (right of way), `carriage_m`, `sidewalk_m`, `median`, `elevated`, `one_way`; and `Blocks`: closed polygons
bounded by edges, each with `id` (row-major by centroid), `district`, `land_use`, `faces` (its edges with the edge's class),
`area_m2`, `slope`. The raster of kinds (`K_STREET` etc.) is kept as a derived product for the consumers that read lots
(`BCityMap`), but a street is now a band of `row_m` inside the block cell, not a whole cell.

**Rules (real ranges; all config).**
- Right of way by class: motorway 40-50 m (elevated on its A2 corridor, with ramps), arterial 25-35 m (2 x 2 lanes, median,
  4 m sidewalks), collector 18-22 m, local 10-14 m (2 lanes + parking + 2.5 m sidewalks), lane / alley 4-6 m, service 3 m.
  The A2 file already gives `width_m` for the drawn roads; the local grid takes the table.
- Block target size by land use (long x short, m): `cbd` 80-120 x 60-80; `commercial` / `mixed` 80-110 x 60-80;
  `residential_mid` 100-140 x 60-90; `residential_low` 150-250 x 80-120; `informal` 30-60 irregular with 3-5 m lanes;
  `industrial` / `port` 200-400 x 150-250; the old core (`rebel_cell` territory) 50-90 irregular with a 10-20 degree
  grid rotation per neighbourhood. Blocks longer than the target are split by a local street; blocks smaller than 0.5 x the
  target merge with a neighbour (the local street between them is dropped).
- Grid orientation per neighbourhood: aligned to the nearest arterial or the coast within 300 m, else the district's
  base bearing (A2 neighbourhoods give centres; the bearing is seeded once per neighbourhood in [-20, 20] degrees of the
  district's). Corp territories are orthogonal to their HQ axis.
- Slope: local streets avoid grades over 12 % (switch to the contour direction, or a stair street in the old core);
  blocks on slopes over 25 % are open land (today's `city_a2_max_build_slope` 0.3).
- Hygiene as today (`CityA2Streets.tidy`: no dead ends but flagged culs-de-sac, no islands, a street to every Site, quays).
- Alleys: `residential_mid` and `commercial` blocks deeper than 70 m get a 5 m rear lane down the middle on `alley_share`
  (0.4) of blocks; `industrial` blocks get a service road loop.

**Config.** `city_streets.tres`: the two tables above, `alley_share`, `rotation_deg`, slope limits.

**Stream.** `CITY_STREETS_STREAM`; per-neighbourhood sub-seed for bearing and phase, per-block sub-seed for the split /
alley draws.

**Tests.** Every block is closed and simple; every block face touches exactly one edge; block areas per land use fall in
the target band for 90 % of blocks; no local street steeper than the limit; the street graph is one connected network
(islands = 0); a digest.

### 2.3 S3. Density and height heatmap

This is the user's "hotmap". It is a real field, materialised once per city, read by every later stage and by the view.

**Inputs.** `ZoneMap` (land use, `d_centre`, `d_hq`, `transit`), `Blocks`, terrain (height, slope, water distance), the
corp table.

**Outputs.** `DensityField` per block: `far` (floor-area ratio, floor area / block area), `mean_h_m`, `max_h_m`,
`coverage` (site coverage 0-1), `p_tower` (share of parcels allowed a tower), `grain` (parcels per 100 m of frontage),
`retail_front` (share of street frontage that gets ground-floor retail), `night_k` (activity at night, for lit shares and
signage), plus the same values sampled onto a coarse grid (every 4 blocks) for the far LOD and the map's "hotmap" read.

**Rules.**
- Base FAR by land use (config, real ranges): `cbd` 8-15; `commercial` 4-7; `mixed` 3-5; `residential_mid` 1.5-3;
  `residential_low` 0.3-0.8; `informal` 1.5-2.5 (low rise, high coverage); `industrial` 0.5-1.2; `port` 0.3.
- Gradient from the centre (Clark's law): `far *= exp(-k * d_centre_km)` with k = 0.12 for the pull of the old city, and the
  same term for each corp HQ with its own k (Orbital steep and tall, Meridian flat), taking the max of the pulls. This replaces
  `city_a2_core_falloff`, `city_a2_hq_rise`, `city_a2_hq_rise_lots`.
- Transit bump: within 400 m of a station `far *= 1.4`, fading to 1 at 800 m (the 5-10 minute walk rule).
- Waterfront: the first block from the sea is promenade or low (0.5x, `coverage` 0.3), the next two blocks step down to
  0.7x (today's `city_a2_waterfront_*`); the river keeps frontage (0.8x).
- Slope and height: FAR x (1 - smoothstep(10 %, 25 %, slope)); nothing over `max_build_h` (today 42 BU -> in metres).
- Smoothing: a 3x3 block box blur weighted by block area, then a block-scale value-noise term (today's `_vnoise`, block 8
  lots -> 3 blocks) at +-15 %, so neighbouring blocks differ but districts read as plateaus.
- Height from FAR and coverage: `mean_h_m = far / coverage x storey_m(use)`; `coverage` by land use (`cbd` 0.45,
  `commercial` 0.6, `mixed` 0.65, `residential_mid` 0.6, `informal` 0.85, `industrial` 0.5). `max_h_m` = mean x
  `peak_k(use)` (cbd 3.0, commercial 2.2, mixed 2.0, residential 1.6, industrial 1.3, informal 1.4): the tallest building in a
  real district is 2-3x its mean, 4-6x in a CBD when a landmark stands there (the corp HQ is that landmark and is authored).
- Corp HQ precinct: `far` and `max_h_m` from the corp's table (`tower_bias`), the plaza blocks at coverage 0.
- `retail_front`: arterial and collector faces 0.9 in `cbd` / `commercial`, 0.6 in `mixed`, 0.25 in `residential_mid`,
  0.5 on `informal` lanes (market streets), 0 on local faces of `residential_low` and on `industrial`. `night_k` from land use
  (commercial 1.0, mixed 0.8, cbd 0.6, residential 0.5, industrial 0.3) and the corp's night bias.

**Config.** `city_density.tres`: the FAR, coverage, peak and retail tables, k per pull, the transit and waterfront bands,
noise amplitude and cell.

**Stream.** `CITY_DENSITY_STREAM`: the noise lattice only.

**Tests.** The field is smooth (no block differs from its 3x3 mean by more than the noise amplitude + the land-use step);
`far` by land use within the table bands; monotone in `d_centre` once the noise is removed; a station block is denser
than its ring; a digest. The map view can draw this field directly as a debug heatmap (a tool, not a view feature).

### 2.4 S4. Parcels and lots

**Inputs.** `Blocks`, `DensityField`, `ZoneMap`.

**Outputs.** `Parcels` per block: polygons (m) with `id` (perimeter order), `front_face` (the block edge, so the street
class), `frontage_m`, `depth_m`, `corner` (two fronts), `rear_lane`, `use` (the parcel's land use after the mix), and the
left-over `court` (the block interior not parcelled: courtyards, yards, a plaza).

**Rules (the OBB / skeleton subdivision real planners use).**
- Lot depth by land use: `cbd` 30-45 m, `commercial` / `mixed` 25-40 m, `residential_mid` 25-35 m, `residential_low` 30-40 m,
  `informal` 8-15 m, `industrial` whole block halves. A block deeper than 2 x depth keeps an interior court (or the alley of S2
  splits it into two rows of parcels back to back).
- Frontage by land use (drawn from a log-normal per parcel, clipped; config gives median and spread): `cbd` 30-60 m (median
  40), `commercial` 12-30 (18), `mixed` 10-25 (15), `residential_mid` 15-30 (20), `residential_low` 12-20 (15), `informal`
  4-8 (6), `industrial` 60-150 (90). The frontage draws walk each block face from its lower-id corner; the last parcel absorbs
  the remainder if it is under 0.6 x the median, else it stands.
- Corner parcels are the first on each face and take the larger of the two frontage draws; they are flagged `corner` (two
  fronts, no party wall on the street side).
- Assembly: with probability `assembly_k(use)` (cbd 0.5, commercial 0.25, mixed 0.15, else 0.05) two or three consecutive
  parcels merge into one (the tower site). The assembled parcel is the one that can meet `max_h_m`; others are capped at
  `mean_h_m x 1.5`. The assembled parcel per block is chosen first by the block's sub-seed among parcels whose frontage can hold
  a tower floorplate (>= 30 m), ties by parcel id.
- Sites (the game's Exploit buildings) and the HQ precinct are parcels fixed before the draw: the Site's parcel takes the
  Site lot's footprint rule (today `KeyLots` footprint in BU) and is flagged `site`; nothing merges into it.
- `informal`: no straight subdivision; parcels are a jittered 6 x 10 m grid with 1.5 m gaps, lanes every 4-6 parcels.
- `industrial` / `port`: 1-3 parcels per block, each with a yard (coverage 0.5); the port terminal polygon is one parcel.

**Config.** `city_parcels.tres`: the depth and frontage tables (median, spread, min, max), `assembly_k`, the tower floorplate
minimum, informal grid numbers.

**Stream.** `CITY_PARCELS_STREAM`; per-block sub-seed `derive(seed, "parcels", [block_id])`.

**Tests.** No two parcels overlap; every parcel's `front_face` is a street edge; frontage distribution per land use within
the band (over 500 blocks the median within 10 % of config); corner parcels exist on every corner of a rectangular block;
Site parcels keep their footprint; a digest; tie: a block whose seed picks two equal tower candidates picks the lower id.

### 2.5 S5. Buildings: typed and sized to the heatmap

**Inputs.** `Parcels`, `DensityField`, `ZoneMap`.

**Outputs.** `Buildings` per parcel: `type` (`rowhouse`, `walkup`, `res_slab`, `res_tower`, `office_slab`, `office_tower`,
`corp_tower`, `retail_box`, `warehouse`, `factory`, `civic`, `shed`), `h_m`, `storeys`, `ground_h_m`, `storey_h_m`,
`footprint` (polygon within the parcel: coverage and setbacks applied), `massing` (`podium_h_m`, `tower_footprint`,
`setbacks` [(h_m, inset_m)], `roof` flat / sawtooth / pitched-low), `basements` (count), `front_setback_m`, `rear_yard_m`,
`age` (0-1, old to new: picks material and detail vocab), `retail_ground` (bool), `lit_seed`, `palette_id`, `corp` (the
territory), `landmark` (false; the HQ glbs are landmarks and bypass this stage).

**Rules.**
- **Budget per block.** Target floor area `A = far x block_area_m2`. Parcels are given heights so that
  `sum(footprint_i x storeys_i) ~ A` within +-10 %: draw each parcel's height from a log-normal with median `mean_h_m` and
  sigma by land use (cbd 0.55, commercial 0.45, residential 0.3, informal 0.2, industrial 0.25), clipped to [storey_h, max_h];
  the assembled tower parcel draws from [0.6, 1.0] x `max_h_m`; then scale all non-fixed heights by the ratio `A /
  sum`, re-round to whole storeys, repeat once. This is what makes a block "meet the heatmap average" with a real spread (a
  few tall, many mid, some low) instead of one height per kind.
- **Type from use, height and frontage** (checked in order): `corp_tower` if in a corp precinct and h >= 60 m;
  `office_tower` if office use and h >= 40 m; `office_slab` if office use; `res_tower` if h >= 36 m (12 storeys);
  `res_slab` if frontage >= 30 m and h >= 15 m; `walkup` if 3-7 storeys; `rowhouse` if <= 3 storeys and frontage <= 9 m;
  `warehouse` / `factory` / `shed` for industrial by height (shed < 7 m, warehouse 7-14 m, factory with a sawtooth roof);
  `retail_box` for a commercial parcel under 2 storeys with frontage >= 20 m; `civic` on A2 plazas and markets.
- **Storey heights (m):** residential 3.0 (ground 3.0, or 4.5 with retail); office 3.9 (lobby 5.0); corp 4.2 (lobby 8-12);
  industrial single volume 6-12 or 4.5 per storey; retail box 5.0. `storeys = floor((h - ground - crown) / storey)` and the
  remainder goes to the crown (FACADE_RULES A3; kept).
- **Coverage and setbacks:** footprint = parcel inset by `front_setback` (0 in cbd / commercial / informal, 3-5 m in
  residential_low, 10-20 m in industrial yards) and `rear_yard` (parcel depth - max habitable depth: 14-18 m for
  double-loaded residential and office floorplates, so a 35 m deep parcel yields a 17 m deep building and an 18 m yard);
  coverage is then checked against the block's `coverage` and the yard grows if over.
- **Massing:** buildings over 25 m on a street under 30 m wide take a street-wall podium at 20-25 m (1:1 to the street
  width, the sky-exposure rule) and a tower set back 3-6 m; towers keep slenderness <= 1:7 and floorplates 800-2,500 m2;
  a second setback at 2/3 h on `office_tower` / `corp_tower` with probability 0.4; `res_tower` on a 2-3 storey podium with
  retail. Roofs flat (parapet 1.0 m) except `factory` (sawtooth) and `residential_low` (low pitched, 20 degrees).
- **Basements:** rowhouse / walkup 0-1 (3 m), slabs and towers 1-3 (3.5 m each, parking), corp 3-4, industrial 0, informal
  0. The count feeds S8.
- **Age:** old core 0.1-0.4, informal 0.3-0.6, residential_mid 0.3-0.7, cbd 0.6-1.0, corp precinct 0.9-1.0; it picks the
  material family (brick / render / concrete / glass) and the detail vocabulary (fire escapes and tanks on old, plant screens
  and cleaner rails on new).
- **Retail ground:** `retail_ground = rng < retail_front(face)` for the parcel's front face; always on a corner parcel in
  commercial / mixed; never on industrial or corp precinct faces except the podium.
- **Corp identity:** in a corp territory the tower parcels take the corp's `massing_bias` (Orbital: slender glass, 1:8
  allowed and crowns; Halcyon: wide slabs; Meridian: low port sheds, only the HQ tall; Solace: the plinth and mid-rise, as
  `city_sol_*` today), and `palette_id` = the corp's.

**Config.** `city_buildings.tres`: height sigma per use, the type thresholds, storey table, setback table, slenderness and
floorplate bands, basement table, age bands, corp bias table.

**Stream.** `CITY_BUILDINGS_STREAM`; per-parcel sub-seed `derive(seed, "building", [block_id, parcel_id])`.

**Tests.** Block floor area within +-10 % of target for 95 % of blocks (a sample of 500); height distribution per land use:
median within 10 % of `mean_h_m`, p95 <= `max_h_m`; no tower slenderer than the band; every building has whole storeys and a
crown < one storey + crown max; type invariants (a `rowhouse` is <= 3 storeys, a `warehouse` has no retail); footprint
inside its parcel; Site parcels keep their footprint; a digest; CPU twin: `storeys` and `ground_h` equal what the facade spec
(S6) reads.

### 2.6 S6. The building unit: facade generation on zoom

This is FACADE_RULES Part A, now fed by a typed building instead of a guess, and it is a **pure function of the building
record** so it can be computed per building when a chunk enters the District band (and thrown away), or precomputed for a
capture. Same inputs, same unit, at every zoom.

**Inputs.** One `Building`, its parcel and block (for face classes), the neighbours' heights (for exposed party walls), the
street class of each front, `night_k`, `palette_id`.

**Outputs.** `UnitSpec`:
- `faces`: per polygon edge `class` (front primary / front secondary / side / rear / party / party_exposed), `len_m`,
  `pier_m`, `bays` (count, equal widths), `window` (w, h, sill per type), `mullions` (for ribbon / curtain), `storefront`
  (shop units: bay ranges, door end, fascia band, awning flag);
- `floors`: ground height, storey height, mechanical floors (index list), crown height;
- `units`: occupancy units (flats of 2-4 bays, office half-floors, whole floors, shop units) each with a seed;
- `details` (S7 reads this): candidate anchors on the grid (sill centres, pier lines, roof core, parapet corners, party-wall
  blank rect, fascia band, podium edge);
- `materials`: base family, trim, glass tint, frame colour, from `age`, type and `palette_id`.

**Rules** (FACADE_RULES A2-A5 adopted with these changes):
- Face class comes from the parcel: a face on a street edge is a front (two on a corner); a face shared with a neighbour's
  parcel is a party wall; the part above the neighbour's `h_m` is `party_exposed`; the face on the rear yard is rear; the rest
  side. No sampling of street lots.
- Bays: corner piers by type (residential 0.6 m, office 0.9 m, corp 1.2 m, industrial 0.6 m), bay targets residential 3.0-
  3.6 m, office 7.5 / 8.1 / 9.0 m (one per building), industrial 6.0 m, corp 9.0 m; `n = round(clear / target)`, equal widths,
  the same on every floor of the face; rear faces keep the bay grid with smaller windows.
- Windows per bay: residential 1 (or 2 on bays over 3.3 m, per building) of 1.2-1.5 x 1.5 m, sill 0.9 m; office ribbon with
  1.5 m mullions, sill 0.8 m, head 2.9 m; corp curtain wall with 1.5 m mullions and spandrels; industrial a clerestory band
  1-2 m under the eave plus roller doors at grade (one per 12 m on the yard face); window-to-wall ratio lands at 20-35 %
  residential, 40-70 % office, 70-90 % curtain wall, < 10 % industrial (a test checks the ratio per type).
- Ground floor: retail band (stall riser 0.4 m, glazing to a 3.2 m transom, fascia 0.8 m, shop units of 1-2 bays with a
  minimum 4.5 m, one door each at a seeded end, vacancy 5-15 % as dark units) when `retail_ground`; else a residential lobby
  door in the centre bay with 1-2 small windows per bay; office / corp a double-height glass lobby over the middle bays.
- Mechanical floors: office every 12-18 floors (seeded once), corp every 15, res_tower every 20; louvres across the face,
  on the floor grid (replaces `zr_mech`).
- Lit units and the hour: FACADE_RULES A5 as written (unit seeds, monotone occupancy curves per type, stair core, lobby,
  crown always lit), with `night_k` of the block scaling the curve and the corp's tint for corp towers.
- Party walls carry no windows; exposed party walls are blank in the base material, and they are where billboards go (S7).

**Config.** `city_facade.tres` = FACADE_RULES' `facade_rules` block (metres), plus the window-to-wall bands.

**Stream.** `CITY_FACADE_STREAM` as FACADE_RULES A0; per-building sub-seed `derive(seed, "facade", [block_id, parcel_id])`.

**Tests.** FACADE_RULES B1's list (determinism digest, equal bays aligned across floors, no windows on party walls, ties by
id, no `randi`) plus: window-to-wall ratio per type in band; a unit is all lit or none except flats (contiguous); a later
hour never lights a dark unit; the shader table equals the CPU twin on a grid of (along, z) samples.

### 2.7 S7. Details

**Inputs.** `UnitSpec`, `Building`, the zoom band (which kinds are built, not what they are).

**Outputs.** `DetailList` per building: items `{kind, anchor (face, bay, floor | roof), transform (m), variant, colour,
text_id}` for: `ac_window`, `ac_roof`, `blade_sign`, `fascia_sign`, `billboard_wall`, `billboard_roof`, `holo`,
`fire_escape`, `downpipe`, `pipe_rack`, `water_tank`, `tv_antenna`, `comms_mast`, `aircraft_light`, `plant_screen`, `vent`,
`awning`, `balcony`, `satellite_dish`, `laundry` (informal), `roller_door`, `dock_lamp`, `street_number`.

**Rules** (FACADE_RULES A7 adopted; tied to type, face, height and age):
- `ac_window`: residential and informal only, under a sill, at most one per flat, share by age and corp (old 0.5, new 0.2,
  Solace residential 0.05 since it sells climate; informal 0.7, plus `satellite_dish` 0.3 and `laundry` on balconies 0.4);
  never on corp or office (they get `ac_roof` in a grid inside the plant screen, count = roof area / 25 m2).
- Signs: `fascia_sign` on every occupied shop unit; `blade_sign` at the door-end pier on 0.5 of shop units (never two on one
  pier), 3-6 m tall from 3.5 m; a tall blade (2-6 storeys) at the corner pier of buildings >= 4 storeys on commercial / mixed
  faces with `night_k` >= 0.8, share 0.3; words from `zr_sign_words` (content), family by corp territory.
- `billboard_wall`: on `party_exposed` rects of at least 8 x 6 m that face a street of class collector or wider, one per wall,
  on 0.6 of eligible walls in commercial / cbd, 0.3 elsewhere; `billboard_roof` on flat roofs of <= 6 storeys fronting an
  arterial or motorway, set back 1.5 m, share 0.35.
- `holo`: corp towers and landmarks only (crown and podium edge, max 2); plus one civic holo per `cbd` block face on an
  arterial (the ad-tower of the picked city look) on share 0.15 -- this is the game's look, and it is still a rule (where ads
  earn money: high traffic, high visibility).
- `fire_escape`: `walkup` of 3-7 storeys with `age` < 0.5, rear or side face (front is the open question from FACADE_RULES),
  one stack per eligible face on 0.6, on a bay line, landings every floor, drop ladder.
- `downpipe` every 3 bays on rear faces and at corner piers of sides; `pipe_rack` at 4-6 m on industrial sides and rears.
- `water_tank`: residential and office with `age` < 0.6 and 6-20 storeys, one per building on 0.7, over the stair core.
- `tv_antenna` 1-3 on residential roofs with age < 0.7; `comms_mast` on towers over 60 m; `aircraft_light` over 45 m;
  `plant_screen` covering 15-25 % of office and corp roofs over the core, vents inside it; `balcony` on `res_slab` /
  `res_tower` fronts on 0.5 of buildings (every bay, every floor above the podium; this is the Asian mid-rise look).
- `roller_door` and `dock_lamp` on the industrial yard face; `awning` on 0.4 of shop units in mixed / informal.
- Collision order A7.1 to A7.9, grid-snapped, drop when it does not fit (never move off the grid).

**Config.** `city_details.tres`: every share, size and band above.

**Stream.** `CITY_DETAILS_STREAM`; per-building sub-seed `derive(seed, "details", [block_id, parcel_id])` and per-item
channel so adding a kind does not reshuffle the others.

**Tests.** FACADE_RULES B4's list (no overlap with openings, AC under sills only, escapes only on eligible faces, holos only
on corp / landmark / the civic rule, billboards only on exposed party walls and allowed roofs, counts match shares over a
sample, digest) plus: no detail on a `party` face that is not exposed; a `shed` has no sign; an informal block has no
plant screen.

### 2.8 S8. Underground (the netrun cutaway's rule-based fill)

**Inputs.** `Buildings` (basements), `StreetGraph` (class, row), A2 `undercity_tunnels`, rails with tunnels, metro stations,
rivers, terrain, the corp territory.

**Outputs.** `Underground` per street edge (and per block): strata along the edge as depth bands with contents:
`utility` (0.6-2.0 m: power, telecom, gas, water mains as pipe runs across the section), `sewer` (2-5 m under the
carriageway centre, 0.9-1.8 m dia; a trunk 3-6 m dia at 6-15 m under arterials), `storm` (under the kerb), `basement`
slabs per building (count x 3.5 m, parking or plant), `service_corridor` (2.5 x 3 m under the sidewalk on cbd / corp
streets and in the undercity polygon), `metro` (a cut-and-cover box 8 x 6 m at 10-15 m under rail tunnel polylines; a
station box 20 x 10 m at the station), `tunnel` (the A2 undercity: 4 x 4 m at 6-10 m), `rock` / `fill` / `water_table`
(the terrain: fill 1-3 m, then soil, bedrock at `rock_depth_m` from the terrain's height, the water table at sea level + 1 m
near the shore). Each is a box or a polyline with a profile, in metres, with a material id.

**Rules.** Every room the netrun puts underground must lie in a volume this stage produced (a basement, a service corridor,
a metro box, a tunnel); `BCityMap` asks `Underground.slots_along(edge)` for legal boxes instead of a config depth. Corp
territories add a `service_corridor` under every street and a `data_vault` box under the HQ precinct; the old core has the
undercity tunnels; informal has nothing but shallow utilities and a storm drain.

**Config.** `city_underground.tres`: depth bands, sizes, shares, rock depth.

**Stream.** `CITY_UNDERGROUND_STREAM`; per-edge sub-seed.

**Tests.** No two volumes overlap in a section; a basement never crosses the parcel line; a sewer sits under the
carriageway; every netrun underground room lies inside a volume (a `BCityMap` test); a digest.

### 2.9 Data summary

```
CityData (per city seed; pure, cached per seed like CityA2Builder._lots today)
  scale: m_per_bu, plan_scale, lot_bu
  zones:      ZoneMap        raster per block cell (PackedByteArray land_use, terr, ...; PackedFloat32Array d_centre, transit)
  streets:    StreetGraph    nodes, edges (class, row_m, polyline m)  +  the derived lot-kind raster for BCityMap
  blocks:     Blocks         polygons, faces, land_use, area
  density:    DensityField   per block: far, mean_h, max_h, coverage, p_tower, grain, retail_front, night_k  (+ coarse grid)
  parcels:    Parcels        per block: polygons, front_face, frontage, depth, corner, use
  buildings:  Buildings      per parcel: type, h, storeys, footprint, massing, basements, age, retail_ground, palette, seeds
  underground: Underground   per edge / block: strata volumes
  on demand:  UnitSpec(building), DetailList(building)   (pure functions; cached by the view per chunk)
```

`CityModel.prisms` is rebuilt from `Buildings.massing` (podium, tower, setbacks as 1-3 prisms per building, as today's
extrusions), so the renderer, picking and `BCitySource` keep their shapes while the data under them changes.

---

## 3. LOD / zoom model

Bands are `CityZoomRules` (ppb at the focus) as today; the edges are retuned once for the new `lot_bu`. What each band
generates and shows:

| Band (focus ppb) | Generated | Shown | Consistency rule |
|---|---|---|---|
| **City** (map pose, < ~1 ppb after retune) | S1-S5 for the whole city (one pass, cached per seed, on the worker threads as today) | Blocks as merged masses: far blocks draw one prism per block at `mean_h` with a `max_h` spike on the tower parcel (today's far LOD, `CityLod.prism_far`); near blocks draw every building's massing prisms; the shader draws lit windows per **unit** from the unit seed with the bay count rounded (no per-pane hash); the heatmap read is the real `DensityField`: glass towers where `far` is high, dark low roofs where it is low; corp palettes, HQ beams, Site markers | the merged block mass is the sum of the same buildings: `sum(footprint x h) / block_area` equals the block's FAR, so the skyline a far block shows is the one its buildings make when they appear |
| **District** | `UnitSpec` for the buildings of the chunks in frame (per chunk on entering the band, cached; about 300-800 buildings) | massing prisms; the facade shader on the rules path (floor lines, piers, bays, storefront band, lit units, billboards as emissive rects in the spec texture) | the shader reads the spec texture (FACADE_RULES B1): the same bays and the same lit units at every closer band |
| **Near / Raid** | `DetailList` for the kinds that read at this scale: blade signs, billboards, holos, plant screens, tanks, antennas, balconies | MultiMesh details (`DressReveal` visibility ranges), the storefront band as geometry, street furniture from `StreetGraph` (lamps every 25-40 m, kerbs at the real row), traffic streaks on the real carriageway | details sit on the spec's anchors, so a sign at Near is where the facade already had its fascia at District |
| **Street / Close (netrun)** | every kind: AC units, escapes, pipes, awnings, doors, street numbers; the `Underground` section for the edges in frame | the frontage parcels as full units; the cutaway rooms in real storeys and basements; the underground strata | the room box is a storey of the unit (`storeys`, `ground_h`, `basements` come from S5 / S6, not `zr_room_*` constants) |

"Same seed -> same unit": every per-building value is `derive(city_seed, stage, [block_id, parcel_id, ...])`, never a
function of the camera, the chunk, the build order or which band first asked for it. A capture tool dumps the `UnitSpec`
digest of a named building at each band and the test asserts the four digests are equal.

Build cost: S1-S5 is one pass of about the size of today's `_subdivide` plus a parcel loop (estimate: 1-3 s on the workers for
option B, to be measured); `UnitSpec` is O(faces x bays) per building, microseconds; details are O(items).

---

## 4. Keeping the look

The picked looks (`alt_C3`, `city_02_site_hover`, `alt_E3_*`, `street_overview`) are: a navy-black city with a few hot
pink / cyan / amber / lime emissives, lit-window carpets that read as texture at the map, blade and box signs in the fonts
that ship, holo ad boards on towers, grease-pencil marks (TARGET, HOME, the route pen line) and sticker labels over the
city, corp zones read by colour, sign spill and wet-road reflections on the street, light fog. None of that depends on
random windows; it sits on top of structure like this:

- **Palette and light are a layer, not a rule.** The unit decides *where* a window, a sign, a board is; the look decides its
  colour and intensity: `palette_id` per corp territory and land use (today's `terr_colors`, `art_tint`, `window_colors`,
  `NeonCity.INKS`) maps to glass tint, lit-unit temperature, sign family and trim. Keep `CityCorpColor` and the corp inks as
  the territory layer; keep `city_post` (ink, bloom, grade) untouched.
- **The lit carpet becomes lit units.** At the map pose a window is under a pixel; the carpet's density is the share of lit
  units x `night_k`, which the designer tunes per land use (the `occupancy` table), so the map keeps its sparkle but the
  sparkle clusters by flat, floor and street as real cities do. A separate `on_city_map` switch (FACADE_RULES B6) lets the
  judged map look stand until the designer accepts the new one side by side.
- **Neon and signs follow the rules that make neon real:** commercial faces, shop units, party walls facing traffic, corp
  crowns. The old-core and informal districts get the densest sign vocabulary (HK / Tokyo frontage), corp precincts the
  sparsest and biggest (one holo, one crown). This is more cyberpunk than the uniform scatter, because contrast is what the
  references have.
- **Corp zone identities** are the S5 `massing_bias` + palette + sign family + detail vocab, written once per corp in config:
  Orbital slender glass and masts; Halcyon slabs and plant screens; Meridian sheds, cranes, dock lamps; Solace the lawn,
  plinth, mid-rise and no AC; Rebel Cell the old core, escapes, tanks, laundry and the most signs.
- **Grease pencil, stickers and the HUD** are view overlays on the world (`CityMapMarks`, `BStreetFrame`); nothing here
  moves them. The route pen line now follows real kerbs and crosses at real corners, which reads better, not worse.
- **Sign spill, wet road, fog, rain, traffic streaks** (A-186 items 8, 9, 11) are view effects that need only the kerb
  line, the lamp positions and the carriageway, all of which `StreetGraph` now provides at real width.
- **HQ landmarks** stay authored glbs on the precinct parcels (FACADE_RULES B5).

The structure and the style do not fight because the structure never picks a colour and the style never picks a position.

---

## 5. The three views

### 5.1 City map

Consumes S1-S5 and the far LOD. What changes for the player: blocks have 6-14 buildings, towers stand on the arterials and
around HQs and stations, districts read as plateaus of height and light with real edges (arterials, parks, water), motorways
are wide and elevated, the old core is fine-grained and crooked. `CityMapMarks`, Site discs, HQ beams, the Heat rail and
`CityZoomTo` (zoom to an exact building) all keep working: a Site is a parcel with a building, picked by `CityModel.pick`
as today. Debug tool: draw `DensityField` as a heatmap over the map (`tools/city/...`, not a game view).

### 5.2 Raid (A-187 / A-188: tighter stop grid, HQ ends edge-parked, free home base)

Today `BCityMap` lays stations `station_row_lots = 12` lots apart across the whole map and `RaidCityCut.cut` rasterises A2
roads at `cell_m` over a `w x h` window; the stops end up a district apart. With blocks and the street graph:

- **Raid grid = the local street graph of one neighbourhood.** The raid window is `grid_w x grid_h` (9 x 5 from
  `b_raid_config.tres`) **blocks** round the target Site, so about 540 x 300 m at option B: one neighbourhood, the B5 plate's
  framing. Raid cells are blocks; road cells are the edges between them (the derived lot raster already gives `BCityMap` its
  `street` array, now one band per edge, so `cut_lots` works unchanged on it).
- **Entries are edge-parked.** The corp path enters at the window edge where the route from the corp HQ crosses the corp
  zone border (S1 gives the border; `RaidCityCut` already picks border road cells farthest from the HQ). The corp HQ and our
  HQ are not in the window: each is a path running off the edge with its symbol parked there (`CityMapMarks` draws the
  symbol at the window edge; no city change needed).
- **Home base.** The safe house is a parcel of the home type (`civic` or `walkup`) placed by rule at the border block on our
  side of the entry (`BCityMap._building_near` on the border block, ties by id), flagged `home`, free. It is the route end;
  the camera frames the window only.
- **Turret and spot cells** (`RaidGrid`) are parcels and corners of real blocks; the raid's "tight local grid" is literally
  the local street grid of that land use (cbd 80 m blocks, informal 40 m lanes), so a raid in the old core is tighter than one
  in a port, which is a real difference the designer may like or cap (open question 4).
- The raid view at the Near band shows the spec facades and the big details (signs, boards, holos), with `quiet` scaling the
  occupancy curves (FACADE_RULES B3).

### 5.3 Netrun street (A-184 to A-186: side-on, cutaways, rule-based underground)

- **The street is an edge of `StreetGraph`** (`BCityMap.netrun_street` already walks lots; it now walks edges and takes the
  far-side block face's parcel list). The frontage is the row of parcels on the far face: unequal frontages, a corner shop, a
  walk-up, a slab, an assembled tower with a podium -- the composition of `street_overview.png` and `alt_E3_overview.png`
  comes from the parcel rule, not from a dressing kit.
- **Rooms are storeys of units.** `BStreetRooms.room_box` reads `Building.storeys`, `ground_h_m`, `storey_h_m` and the
  face's bays, so a room is a whole bay range on a real floor, its cut window is between real piers, and a ground-floor room is
  a shop unit (the fascia stays over it). Rooms above ground sit on floors 1-6 of walk-ups and slabs (A-186: the street at
  grade, no embankment).
- **Underground is S8.** The cutaway below grade shows the section of that edge: utilities, the sewer under the centre line,
  basements under the buildings (parking rows, plant), a service corridor under the sidewalk in corp streets, the metro box
  where a rail tunnel runs, the undercity tunnel in the old core, rock and water table below; rooms go only into basement,
  corridor, metro or tunnel volumes (`Underground.slots_along`). This replaces the fixed two-tier gallery of
  `CityStreetRooms.show_section`; the cut shader (`street_room_cut.gdshaderinc`) and the kit stay.
- **Links are grease pen** (A-186 item 4) drawn by the view along the real paths: sidewalk, stair, catwalk between two
  units' floors, duct in the utility band. The paths are view geometry over S8 / S6 positions.
- **Facades at street scale** are the S6 unit in the shader plus S7 details as meshes: this is the direct fix for items 2 and
  10, and because the same unit draws at the District band, zooming from the map to the street never swaps a building.
- The street's hour (`facade_hour`) is a view value, 23 h by default (FACADE_RULES open question 2).

---

## 6. Migration plan

### 6.1 Keep, replace, retire

| Keep (as is or renamed) | Replace | Retire |
|---|---|---|
| `CityPlanA2`, `city_A2.json`, `CityA2Raster`, `CityA2Terrain`, `CityA2Corridors`, `CityA2Streets.tidy`, `CityPlan` / `make_plan` (HQ spots, Site aims) | `CityA2Builder._subdivide` -> S2 + S4 + S5 (`StreetBlocks`, `ParcelGen`, `BuildingGen`); `_extrusions` / `_height_kind` / `_steer_low_rise` -> S3 + S5 | `city_a2_sub_*` (quarter lots), `city_a2_height_spike`, `city_a2_low_*`, `city_a2_merge_share`, `city_a2_frontage_merge`, `city_a2_hq_rise*`, `city_a2_core_falloff`, `city_a2_edge_step`, `city_a2_block_lots` (all become S3 / S4 / S5 config in metres) |
| `CityModel` (prisms, chunks, picking), `CityMeshKit`, `NetrunFgrid`, `CityView3D` chunk build, far LOD, `CityZoomRules`, `CityZoomTo`, `CityStreetRooms` (cut, kit, links), `StreetRoomKit`, `BStreetRooms`, the cut shader | `CityShapeKit.pick` (hash shape) -> massing from S5 (`CityShapeKit` keeps its mesh families as the massing primitives); `city_building.gdshader` lattice + `zr_facade` -> the rules path (B2 / B3) reading the spec texture; `CityRoofProps`, `CityStreetRooms.show_roofs / show_shops`, `CityStreetPlan` storefront, `DressFrontage`, `StreetDressing` -> S7 `DetailList` + one `facade_details_view` | the per-pane hashes (`zr_kinds`, NA-23c offsets, `win_hot_*` bands, `art_lit` floor bands), `CityFacadeSet` (seed-7 baked facades, re-bake or drop), `CityStreetRooms.show_section` two-tier gallery -> S8 |
| `BCityMap`, `BCitySource` (plain data contract), `RaidCityCut`, `RaidGrid`, `KeyLots` logic | `BCitySource.city` gains parcels, basements and the edge raster; `BCityMap.rooms` / `room_lot` take storey and basement slots from S5 / S8 | `underground_depth_bu`, `storey_bu`, `storey_max` in `b_city_config.tres` (read from the unit) |
| `ArtSeed.derive`, `RngStreams.make_stream`, `IdSort` | `CITY_BLOCKS_STREAM` sequential rng -> per-stage streams + per-entity sub-seeds | - |

### 6.2 Slices, in order (S = under a session, M = 1-2, L = 3-4; "core" = build's pure code, "view" = city3d, "art" = tuning and captures)

| # | Slice | Owner | Cost | Verify visually |
|---|---|---|---|---|
| 0 | **One metre.** `CityScaleConfig` (`m_per_bu`, `plan_scale`, derived `lot_bu`); height tables and every `city_a2_*` size to metres; retune `CityConfig` camera orthos, band edges, `hq_tier_bu`, far-LOD snap, water ripple. Gate: a city that looks like today's at the new `lot_bu` (every lot still one building) so the retune is isolated from the generator change. | core + view | M | map pose, district, street: same composition as today, correct storey and eye scale |
| 1 | **Facade spec on today's prisms** (FACADE_RULES B1 + B2 + B3, with A1's type guess as a stopgap behind `facade_rules.on`). Ships the user's first visible win on the netrun street (items 2, 9-partly) without waiting for parcels. | view (spec pure) + art | L (per FACADE_RULES: ~4 sessions) | netrun street fixture and in-game; raid; map with the `on_city_map` switch off |
| 2 | **S1 zones + S3 density field** as pure data (land use, use mix, FAR, heights per block), with the debug heatmap tool. No render change yet except heights now come from the field (replacing `_extrusions`' multiplier chain). | core | M | map pose: plateaus and gradients, towers around HQs and stations, waterfront step-down |
| 3 | **S2 streets and blocks** (class rows, block size by land use, grid bearing, alleys) + the derived lot raster for `BCityMap`. | core | L | map: wide arterials and elevated motorways, block grain per district, the old core crooked; raid cut still validates |
| 4 | **S4 parcels + S5 buildings** (frontage draws, assembly, the block floor-area budget, types, massing, basements, age). `CityModel` builds prisms from massing; `CityShapeKit` becomes the massing primitive set. `BCitySource` hands parcels. | core + view | L | map: 6-14 buildings per block, one tower per dense block, podiums on narrow streets; district: unequal frontages; the netrun frontage composition |
| 5 | **S6 from typed buildings** (drop the A1 guess; faces from parcels; party walls real). | core + view | S | street: blank party walls above lower neighbours, corner piers, storefront units aligned to bays |
| 6 | **S7 details** (FACADE_RULES B4 on the spec anchors, all kinds; retire `CityRoofProps` rules, `show_roofs`, `show_shops`, `DressFrontage`). | view + art | L | street and raid: AC under sills, blades at doors, boards on party walls, escapes on rear faces, tanks over cores; the map's roofs agree with the street's |
| 7 | **S8 underground** + `BStreetRooms` / `BCityMap` on real storeys and basements; retire the two-tier gallery. | core + view | L | netrun: street at grade, the section shows utilities / sewer / basements / corridor / metro / rock, rooms inside them |
| 8 | **Raid on the block grid** (A-187 / A-188): raid window in blocks, edge-parked HQ ends, home base parcel. | core + view | M | raid plan: stops one neighbourhood apart, B5 framing, THEN / END readable |
| 9 | **Corp identity tables** (massing bias, palette, sign family, detail vocab per corp) and the look pass (FACADE_RULES B5 landmarks, B6 captures, retire the old paths). | art | M | side-by-side with `alt_C3`, `alt_E3_*`, `street_overview` |

Slices 1 and 2-3 can run in parallel (different files); 4 depends on 2-3; 5-7 on 4; 8 on 3 (and reads 4 for the home parcel);
9 last. Total about 14-18 sessions, with the user's complaint answered after slice 1 and the city reading as real after 4.

**How FACADE_RULES B1-B6 fits:** B1 = the `UnitSpec` of S6 (its A1 type guess is temporary and goes at slice 5; A2 face
sampling is replaced by parcel adjacency at slice 5); B2 and B3 = the District / Street shader path of section 3, unchanged;
B4 = S7, extended by type, age and corp vocab, and it absorbs the existing kits; B5 unchanged; B6 unchanged, run at slices 1,
6 and 9. Its `facade.m_per_bu` becomes `CityScaleConfig.m_per_bu` (slice 0) so there is one metre, and its
`CITY_FACADE_STREAM` is one of the per-stage streams.

### 6.3 Risks

- **The map look moves twice** (slice 0 rescales, slice 4 re-grains). Mitigation: capture the whole-city pose and the
  District band at every slice against `alt_C3` / `city_02_site_hover`; keep the `on_city_map` switch for the facade path;
  the designer rules once at slice 4 on a side-by-side.
- **Build time and instance count.** Parcels raise building count 3-6x in dense blocks and lower it in sprawl. The far LOD
  draws blocks as one mass, so the drawn count at the map pose can fall. Measure at slice 4 (`city_a2_budget_s`, the prewarm
  workers); if over, cap `grain` per land use in config.
- **`BCityMap` and the golden tests.** The rules core is bit-exact with the prototype on a given layout; `RaidCityCut`
  and `BCityMap` read plain lot data, which slice 3 keeps (a derived raster). The city-mode tests (`test_b_city_map`) need
  new fixtures per slice; golden mode is untouched.
- **Seed changes.** Every slice changes which building stands where for a given seed. Saves hold the city seed, not the
  city, so old saves load a different city. Acceptable before ship; flag in DECISIONS.
- **Content.** Hero facades baked for seed 7 (`CityFacadeSet`) and the HQ compound plates assume the old lot size; re-bake at
  slice 9 or drop.
- **Shader cost at the new scale.** More facade pixels at the map pose because blocks are wider; the rules path removes 6-10
  hashes per fragment, so the net should be flat. Profile at slices 1 and 4 with `run_windowed.py`.
- **Scope creep in S2.** Real street networks are an endless subject; the slice stops at class rows, block sizes, bearing
  and alleys. Curved locals, cul-de-sac suburbs and one-way systems are later.

### 6.4 Tests that gate each slice (besides the per-stage lists)

Determinism digests of `CityData` for three seeds; `test_suite_integrity` manifest entries; the "no bare randi" scan over
`scripts/core/city/`; CPU-twin equality for the facade shader; a `BCityMap` city-mode run per slice; the content validator
on the new `.tres` schemas (`schema_smoke_test` updated); windowed captures through `tools/run_windowed.py` only.

---

## 7. Open questions for the designer

1. **Scale:** option B (the A2 plan read at 1:2, 60 m blocks, 10 km city) or option A (full 20 km, 120 m blocks)? B is
   recommended for the picked looks' grain and for cost.
2. **Grain per corp zone:** should corp territories keep real land-use grain (6-14 buildings per block) or read as campus
   superblocks (1-3 buildings, plazas) as a corporate statement? Recommendation: campus only in the 2-3 block HQ precinct.
3. **The map's lit carpet:** accept lit units (clustered sparkle) on the whole-city pose, or keep the old scatter there and
   use the rules from the District band down? (FACADE_RULES question 4.)
4. **Raid grid size:** fixed `grid_w x grid_h` blocks whatever the land use, or let the old core's 40 m lanes make a
   physically tighter raid than the port's 300 m blocks?
5. **Fire escapes on fronts** (FACADE_RULES question 1): rear and side only as ruled, or old-core fronts too?
6. **Holograms:** corp towers and landmarks only, or the civic ad-tower rule on arterial cbd faces (0.15 share) as drawn
   in `alt_C3`?
7. **Underground vocabulary:** is a metro box under rail tunnels and a service corridor under corp streets the right set,
   and is the data vault under the HQ precinct a place the netrun may go?
8. **Time of night** on the street: fixed 23 h or a campaign clock?
