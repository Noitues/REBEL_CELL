class_name CampaignConfigData
extends Resource

## Config fields N9 retired; the content validator rejects them (retired_field_errors).
const RETIRED_FIELDS: Array[String] = ["corrupted_self_damage", "corrupted_damage_per_major", "corrupted_ram_drain"]
## Global tuning in one place (Section 11). One .tres for the whole game.

@export_group("Heat")
@export var heat_max: int = 100
@export var heat_thresholds: Array[HeatThresholdData] = []

@export_group("Combat")
## N8 (R8): a PARASITE (the retired Botnet status) is this many OUTPUT_DOWN stacks; with
## 0.25 a stack, 2 keeps the old half output. Applies and the v2 -> v3 save migration read it.
@export var parasite_output_down_stacks: int = 2

@export_group("Netrun")
@export var map_layers: int = 7
@export var map_nodes_max: int = 4

@export_group("Campaign")
## Assist mode (Settings.assist_mode): extra free nudges a turn and operative HP multiple.
@export var assist_free_nudges: int = 1
@export var assist_hp_multiplier: float = 1.25
## DISPATCH voice drift (GDD 8.2): campaigns started before stage 1 and stage 2 lines.
@export var dispatch_drift_mid: int = 3
@export var dispatch_drift_late: int = 6
## ART-0 S0 (ruling 5): where saves go. A run from source saves in the project's own git-ignored folder, an exported
## build in the user folder. (v2 port S10: the wheel's combat replays and their keys are gone.)
@export var save_dir_source: String = "res://saves"
@export var save_dir_export: String = "user://saves"
@export_group("Corp theme")
## Plan 2 WH-02 (REPLAN 2026-10-19 A 2.4): the W2 corporation themes' numbers, one section,
## keys and defaults from the WH-01 tables (docs/handoff/plan2/drafts/themes/tables/). WH-02
## adds them unread; each corp slice (WH-11, WH-21, WH-30, WH-41, WH-51) reads its own.
## Solace THE BLOOM: thousandths of a layer (milli); per-tier arrays are T1..T4.
@export var bloom_start_gap_milli_by_tier: PackedInt32Array = PackedInt32Array([4000, 3500, 3000, 2500])
@export var bloom_hq_start_gap_milli: int = 3000
@export var bloom_pace_node_milli_by_tier: PackedInt32Array = PackedInt32Array([500, 600, 650, 700])
@export var bloom_hq_pace_node_milli: int = 700
## Front advance per combat turn, applied at fight end.
@export var bloom_pace_turn_milli: int = 100
## Extra front advance for an HQ ACROSS move.
@export var bloom_pace_cross_milli: int = 500
@export var bloom_dose_push_milli: int = 1000
## Cycles per dose (Mainframe, Terminal option).
@export var bloom_dose_price: int = 15
## Gap clamp after a dose.
@export var bloom_max_gap_milli: int = 5000
## Band ceilings (gap <=): CLOSE, CATCHING.
@export var bloom_close_gap_milli: int = 2000
@export var bloom_catch_gap_milli: int = 1000
## Percent multiplier on node and turn pace with the Virus key (floor division, minimum 1).
@export var bloom_virus_pace_pct: int = 75
## Heat pace multiplier by band (COOL, NOTICED, FLAGGED, HUNTED, PURGE), percent; applies to
## node and turn pace on the street and in the HQ.
@export var bloom_pace_heat_pct_by_band: PackedInt32Array = PackedInt32Array([100, 110, 125, 140, 160])
## Breach key: one-time setback of the front on the first node entry of a netrun.
@export var bloom_breach_setback_milli: int = 1000
## Intel key: percent multiplier on the per-turn fight cost.
@export var bloom_intel_turn_pct: int = 50
## Plan 2 EX-02 / EX-03 (REPLAN 2.3, 2.10; drafts/exploit_buildings/solace.md): the exploit buildings. Each corporation's
## three Exploit types (intel, breach, virus) are a special building each, placed on a city lot (KeyLots).
## `exploit_building_kinds`: "<corp>/<exploit>" -> the building's kind; an absent entry is "key_<exploit>" (an unbuilt key lot).
@export var exploit_building_kinds: Dictionary = {"solace/virus": "culture_garden"}
## How far (lots, Chebyshev) from its Exploit Site's lot a key's building may stand.
@export var exploit_building_reach_lots: int = 24
## The footprint (BU, width along lot i, depth along lot j) and height class of an exploit building, and the clearance
## round it (BU, the border-street width) that the run's start stands outside of. Art-pass may overrule.
@export var exploit_building_lot_w_bu: float = 48.0
@export var exploit_building_lot_d_bu: float = 42.0
@export var exploit_building_height_class: int = 2
@export var exploit_building_clearance_bu: float = 8.0
## How far (lots) beyond the clearance the border street's start lot is looked for.
@export var exploit_building_start_reach_lots: int = 4
## The run shape: outside layers (O0 start through the gate), inside layers, and the per-layer width cap.
@export var exploit_building_outside_layers: int = 4
@export var exploit_building_inside_layers: int = 5
@export var exploit_building_max_width: int = 3
@export_group("City generator")
## Plan 2 NA-12 (D3), kept by the planner city A2 (CITY-A2 step 2 removed the grid generator and its other numbers):
## HQ rects and Site layouts stay `city_gen_edge_lots` inside the city and Sites `city_gen_coast_clear` lots from the
## water; Site layout headings are tried `city_gen_aim_step_deg` degrees apart round each HQ.
@export var city_gen_edge_lots: int = 6
@export var city_gen_coast_clear: int = 4
@export var city_gen_aim_step_deg: float = 15.0
@export_group("City plan A2")
## CITY-A2 (D3, 2026-10-19): every city seed is the art-pass planner city `city_a2_path` (CityPlanA2; step 2: the
## default seed too). A2 metres per lot (20 km over the 165-lot city), the lots rasterised past the city rect, the river
## kinds that are water, the least road half width (lots), and A2 district id -> game territory id (others: Sprawl).
@export var city_a2_path: String = "res://content/city/city_A2.json"
@export var city_a2_metres_per_lot: float = 121.212
@export var city_a2_raster_margin: int = 16
## The plan's parks and cemeteries kept open (true), or built over like any land (false; designer 2026-11-23: complete
## density, the only park is the Solace HQ's, which CitySolaceDistrict lays itself).
@export var city_a2_plan_parks: bool = true
## Inside the ring every lot is built, however steep or high (true; designer 2026-11-23 "Its a metropolis"); false keeps
## `city_a2_max_build_h` / `city_a2_max_build_slope` there too. Outside the ring the hills stay terrain either way.
@export var city_a2_ring_builds_steep: bool = false
## COV2 (designer 2026-11-23, "Something is broken with the river and terrain height mapping"): the terrain's beach falls to the sea
## and lakes only; a river runs in a bed under its level banks at the land's height (CityA2Terrain.river_bed) instead of at sea level
## at the bottom of a canyon the beach carved round it (up to 65 BU deep on seed 7's north river). false = the old canyon.
@export var city_a2_river_bed: bool = false
## COV1 (designer 2026-11-23, coverage-first city, true): (1) the corridor rule clears by the corridor's own footprint (a parcel within
## `city_a2_corridor_m` of a highway / ramp / wall / rail polyline is dropped, the rest of its lot is built) instead of every lot that
## footprint touches; (2) a local street lot no block building reaches takes buildings on the ground beside its street band
## (CityA2Builder._fill_bands). false = the city before.
@export var city_a2_coverage_first: bool = false
@export var city_a2_river_kinds: PackedStringArray = PackedStringArray(["river"])
@export var city_a2_road_half_min: float = 0.5
## DENSE3 (designer 2026-11-20, A-223.7): elevated road class (ring / motorway / truck) -> the deck's half width in plan metres. A
## road of such a class takes only the lots whose square lies within that half width of its polyline, so the raster road is the deck's
## own footprint (the old floor `city_a2_road_half_min` made it 1 to 2 lots wide). {} = every road keeps the floor and its width.
@export var city_a2_road_half_m: Dictionary = {}
@export var city_a2_territories: Dictionary = {"centre": "rebel_cell", "halcyon": "halcyon", "solace": "solace",
	"orbital": "orbital", "meridian": "meridian"}
## Per seed: an HQ centre within `city_a2_hq_jitter` lots of its A2 HQ (draws, then the A2 spot, then the nearest fit),
## the whole rect on land in its own district, `city_gen_edge_lots` inside the city, `city_a2_hq_gap` lots off any other.
@export var city_a2_hq_jitter: float = 4.0
@export var city_a2_hq_tries: int = 24
@export var city_a2_hq_gap: int = 1
@export var city_a2_hq_search: int = 12
## Local streets: per A2 district a seeded spacing (lots, min / max, both axes) and phase; a building cell spans two
## lots with `city_a2_merge_share`; footprints inset `city_a2_inset` lots.
@export var city_a2_block_lots: Vector2i = Vector2i(4, 7)
@export var city_a2_merge_share: float = 0.35
@export var city_a2_inset: float = 0.12
## Building height (METRES since PG0, min / max) by neighbourhood kind (A2 `neighbourhoods[].kind`, a lot inside its radius), else
## &"corp" (a corporation's district), &"old_core" (the Old City), &"sprawl"; within `city_a2_hq_rise_lots` of a
## corporation's HQ heights grow up to x(1 + `city_a2_hq_rise`). Towers over `city_a2_setback_from` (metres) get a setback
## tier (`city_a2_setback`: x inset lots, y share of the height below it); taper range on the top tier.
@export var city_a2_heights: Dictionary = {&"corp": Vector2(101.01, 343.434), &"old_core": Vector2(50.505, 161.616),
	&"sprawl": Vector2(40.404, 141.414), &"industrial": Vector2(40.404, 101.01), &"informal": Vector2(20.202, 60.606),
	&"rail_grid": Vector2(50.505, 141.414), &"suburb": Vector2(30.303, 80.808)}
@export var city_a2_hq_rise: float = 1.2
@export var city_a2_hq_rise_lots: float = 18.0
@export var city_a2_setback_from: float = 181.818
@export var city_a2_setback: Vector2 = Vector2(0.18, 0.6)
@export var city_a2_taper: Vector2 = Vector2(0.85, 1.0)
## Street look: share of a territory's street lots in its corporation's color; traffic by A2 road class (local: &"local").
@export var city_a2_corp_ink_share: float = 0.35
## LOOK L5 (whole-city plate parity, art-pass city_world_a2 "four sub-lots: denser, finer grain"): a single lot of a kind in
## `city_a2_sub_kinds` under the setback height splits with `city_a2_sub_share` into four quarter-lot buildings, inset
## `city_a2_sub_inset` lots, each its own height in the kind's range x `city_a2_sub_h_k`.
@export var city_a2_sub_kinds: Array[StringName] = []
@export var city_a2_sub_share: float = 0.0
@export var city_a2_sub_inset: float = 0.05
@export var city_a2_sub_h_k: float = 0.8
## LOOK L5 suite: a split lot's four stand on a whole-lot plinth this tall (bu; 0 = none), its base part for the NA-11 rules.
@export var city_a2_sub_plinth_m: float = 0.0
@export var city_a2_traffic: Dictionary = {&"ring": 1.0, &"motorway": 1.0, &"truck": 0.8, &"arterial": 0.6,
	&"collector": 0.45, &"local": 0.2}
## The most one seed's A2 plan and subdivision may take (seconds, this machine; the 200-seed sweep asserts it).
@export var city_a2_budget_s: float = 2.0
## CITY-A2 step 2: the terrain (CityA2Terrain). A2's hills (height_m x lot_bu / metres per lot x `city_a2_hill_exag`);
## outside the outer ring road `city_a2_outer_ring` (a closed A2 road id) foothills and mountains rising with the distance
## d (lots) past it: over `city_a2_foot` (d from / to) up to `city_a2_foot_h` metres, over `city_a2_mountain` up to
## `city_a2_mountain_h` metres, shaped by value noise on lattices of `city_a2_noise_cells` lots (broad, fine, ridge) drawn
## from stream `city_terrain` of `city_a2_terrain_seed`; no mountain within `city_a2_mountain_shore` lots of the water; the
## land falls to the sea over `city_a2_beach` lots. The land runs `city_a2_land_margin` lots past the city rect, sampled
## every `city_a2_land_step` lots past the raster.
@export var city_a2_hill_exag: float = 1.5
@export var city_a2_outer_ring: StringName = &"road_001"
@export var city_a2_foot: Vector2 = Vector2(2.5, 25.0)
@export var city_a2_foot_h: float = 121.212
@export var city_a2_mountain: Vector2 = Vector2(28.0, 80.0)
@export var city_a2_mountain_h: float = 606.06
@export var city_a2_noise_cells: Vector3 = Vector3(33.0, 13.0, 40.0)
@export var city_a2_terrain_seed: int = 5101
@export var city_a2_mountain_shore: Vector2 = Vector2(1.2, 7.5)
@export var city_a2_beach: Vector2 = Vector2(0.5, 2.5)
## LOOK L5 (designer 2026-10-20): the shore's blur radius (lots) on the fine ground: the coast runs as a smooth line, not
## lot steps (0 = the lot-grid shore).
@export var city_a2_coast_smooth: float = 0.0
@export var city_a2_land_margin: int = 120
@export var city_a2_land_step: int = 3
## CITY-A2 r2 (art-pass terrain_a2.py): the far horizon ridge, the mountains x(1 + x) rising over y..z lots past the outer
## ring; the raster's fine heights blend into the coarse land over `city_a2_land_blend` lots inside the raster's edge (one
## surface, no step); per-lot jitter lattice (a 4th lattice of the terrain stream, 1 lot cells).
@export var city_a2_mountain_edge: Vector3 = Vector3(0.45, 78.0, 124.0)
## LOOK L5 (whole-city plate parity): the mountains' ridged relief, x metres on hashed value noise of y and z lots (weights 0.7,
## 0.3), rising over `city_a2_relief_from` lots past the outer ring (no stream draw; 0 BU = none).
@export var city_a2_relief: Vector3 = Vector3(0.0, 17.0, 7.0)
@export var city_a2_relief_from: Vector2 = Vector2(10.0, 40.0)
## LOOK L5 (designer 2026-10-20: "more character"): the relief's domain warp, x lots on value noise of y lots (0 = none),
## and a third, finer ridged octave of z x the relief on cells of half its fine cell.
@export var city_a2_relief_warp: Vector3 = Vector3(0.0, 30.0, 0.0)
## LOOK L5 (designer 2026-10-20, the plate's west cliffs; art-pass terrain_a2.py cliff): x metres of sea cliff on the coast
## past the outer ring (rising over 1..6 lots past it), west of A2 x metres `city_a2_cliff_x` (full at .x, none at .y);
## its face rises over shore lots `city_a2_cliff_shore` .x..y and its back falls over .z..w (0 BU = none).
@export var city_a2_cliff: float = 0.0
@export var city_a2_cliff_x: Vector2 = Vector2(-7000.0, -5500.0)
@export var city_a2_cliff_shore: Vector4 = Vector4(0.4, 1.6, 4.0, 14.0)
@export var city_a2_land_blend: float = 12.0
## CITY-A2 r2 (art-pass zoning_a2.py): no building on ground over `city_a2_max_build_h` metres or steeper than
## `city_a2_max_build_slope` (BU per BU); past the outer ring (lots, moved by the terrain's broad noise x
## `city_a2_edge_noise` lots) a lot keeps its building with the chance falling over `city_a2_sprawl_fade` (from, to).
@export var city_a2_max_build_h: float = 424.242
@export var city_a2_max_build_slope: float = 0.3
@export var city_a2_edge_noise: float = 5.0
## PG2 (procgen S3, A-189): building heights come from the density field (CityDensityField, `city_density.tres`) instead of
## `_extrusions`' multiplier chain. Default off = today's city bit for bit.
@export var pg_heights_from_field: bool = true
## PG3 (procgen S2, A-189): the street lines and blocks of the lot raster come from CityStreets (`city_streets.tres`: class rows,
## block size by land use, bearing, alleys) instead of the global arterial / local grid. Default off = PG0 bit for bit.
@export var pg_streets_graph: bool = true
## PG4 (procgen S4 + S5, A-189): the lots of the blocks take parcels (CityParcels) and typed buildings (CityBuildings) instead of one
## building per lot; needs `pg_streets_graph` and `pg_heights_from_field`. The stack of slices 0 + 3 + 4 lands ON together (designer).
@export var pg_parcels: bool = true
@export var city_a2_sprawl_fade: Vector2 = Vector2(0.5, 6.0)
## LOOK L5 (designer 2026-10-20): the city's edge dwindles, not stops: past the outer ring a lot's building chance also
## falls as its ground nears `city_a2_max_build_h` (from x of it) and its slope `city_a2_max_build_slope` (from y of it),
## and within z lots of the plan rect's edge; the building's height shrinks with that chance to `city_a2_dwindle_h_min`.
@export var city_a2_dwindle: Vector3 = Vector3(1.0, 1.0, 0.0)
@export var city_a2_dwindle_h_min: float = 1.0
## LOOK L5 (designer 2026-10-20, height variety): per height kind, the height range's curve exponent (1 = even; over 1:
## mostly low with a few tall) and a share of buildings `city_a2_height_spike` x taller (by a hash of the lot, no draw).
@export var city_a2_height_pow: Dictionary = {}
@export var city_a2_height_spike: Vector2 = Vector2(0.0, 1.0)
## LOOK L5 suite: no spike on a lot within this many lots of an HQ rect (NA-11c HQ zone; 0 = spikes anywhere).
@export var city_a2_spike_hq_clear: int = 0
## LOOK L5 (designer 2026-10-20, the drowned quarter): there `city_a2_sink_share` of the buildings (no Site's) stand
## sunk, their base `city_a2_sink_m` (from, to) metres under the ground and their top under the water.
@export var city_a2_sink_share: float = 0.0
@export var city_a2_sink_m: Vector2 = Vector2(30.303, 70.707)
## Past the outer ring by more than this (lots), open Sprawl land has no local streets either.
@export var city_a2_sprawl_streets: float = 16.0
## LOOK L5 (designer 2026-10-20): no building within this many lots (Chebyshev) of a sea lot (0 = build to the shore;
## rivers keep their frontage, a Site its building).
@export var city_a2_coast_setback: int = 0
## LOOK L5 (designer 2026-10-20): a local street lot with no building lot within this many lots (Chebyshev) is open land
## (0 = keep every street; a Site's streets always stay).
@export var city_a2_prune_streets: int = 0
## Within this many lots of a Site the sprawl does not thin (the run's street keeps its frontage).
@export var city_a2_sprawl_site_keep: int = 8
## CITY-A2 r2 (art-pass zoning `clear`): lots each side of an A2 road of the class kept open under its elevated deck.
@export var city_a2_corridor: Dictionary = {&"ring": 1, &"motorway": 1, &"truck": 1}
## City layout P0 (CITY_GEN_EVAL section 3, rules 1-4; art-pass branch art/city-layout-p0). Corridors: no building lot whose square lies
## within this many METRES of a drawn highway / rail / wall / ramp polyline (class -> metres; {} = rule off). Highway decks are
## 40 m wide, rails 12 m; the rest is safety offset. A Site's own lot is exempt.
@export var city_a2_corridor_m: Dictionary = {}
## Street hygiene (rules 2-4), on when > 0: local street lots that touch the sea, or whose removal leaves a dead end, are given back
## to the land (fixed point, at most this many sweeps); islands of street are joined to the main network by a carved street of at
## most `city_a2_connect_reach` lots, else dropped; every Site gets a street (a flagged cul-de-sac) within `city_a2_site_street_reach`
## lots; every A2 station is a flagged plaza lot joined to the network. Grid lines never cross a park (`city_a2_park_clear`).
@export var city_a2_hygiene_sweeps: int = 0
@export var city_a2_connect_reach: int = 40
@export var city_a2_site_street_reach: int = 12
@export var city_a2_park_clear: bool = false
## Sites avoid A2 road lots, park lots and corridors when any heading allows it (else the old soft score applies).
@export var city_a2_site_strict: bool = false
## Dense-zone fill (> 0): a lot a corridor or a given-back street leaves open, in the dense zone (an A2 district's land more than
## this many lots inland), becomes a park strip (linear park under the decks, promenade along the shore) instead of bare ground.
@export var city_a2_fill_depth: float = 0.0
## A dead-end street run of at most this many lots that joins the network stays as a flagged cul-de-sac (it keeps its frontage).
@export var city_a2_cul_de_sac_max: int = 0
## City layout P1 rule 5 (street hierarchy), on when `city_a2_arterial_lots.y` > 0: one global grid of arterial streets every
## x..y lots (continuous across districts, cell widths drawn from the seed), each cell split by local streets whose period
## (lots between two lines) is `city_a2_local_period` and drifts by at most one lot from cell to cell (so the pitch blends).
@export var city_a2_arterial_lots: Vector2i = Vector2i.ZERO
@export var city_a2_local_period: Vector2i = Vector2i(4, 6)
## P1 rule 12 (light): a ground lot with no street beside it merges with a neighbour that has one (a 1 x 2 building).
@export var city_a2_frontage_merge: bool = false
## P1 rules 7 and 8 (height field), on when `city_a2_height_block` > 0: building heights follow smooth value noise over blocks of this
## many lots (mixed with the per-building draw by `city_a2_height_jitter`), x a falloff from the Old City centre
## (`city_a2_core_falloff`: factor at the far edge, lots at full height, lots at the far edge), blended with the neighbouring
## territory's range across the territory border, stepped down by `city_a2_edge_step` (factor at the edge, lots to full) beside a
## park or the water, and `city_a2_low_break` of the dense lots are low breaks (`city_a2_low_k` x the range's low end).
@export var city_a2_height_block: int = 0
@export var city_a2_height_jitter: float = 0.2
@export var city_a2_core_falloff: Vector3 = Vector3(1.0, 0.0, 1.0)
@export var city_a2_border_mix: float = 1.0
@export var city_a2_edge_step: Vector2 = Vector2(1.0, 1.0)
@export var city_a2_low_break: float = 0.0
## Round 42: the low-break chance is this many times higher within 3 lots of a highway / rail / wall / ramp corridor (1 = no bias).
@export var city_a2_low_break_corr_k: float = 1.0
@export var city_a2_low_k: float = 0.45
## P1 rules 9-11 (waterfront and river): lots within `city_a2_waterfront_lots` of the sea are a park promenade on the first lot and
## low-rise (`city_a2_waterfront_k` x height) beyond; lots within `city_a2_river_reach` of a river are low-rise (`city_a2_river_k`) and
## the first is a riverside park. 0 = off.
@export var city_a2_waterfront_lots: int = 0
@export var city_a2_waterfront_k: float = 0.35
@export var city_a2_river_reach: int = 0
@export var city_a2_river_k: float = 0.5
## P1 rule 10: open sprawl thins in whole blocks of this many lots (0 = lot by lot).
@export var city_a2_sprawl_block: int = 0
## P1 rule 6: the lot under a ramp end becomes a (flagged) street lot when it is ground, bare or park.
@export var city_a2_ramp_land: bool = false
## P1 rule 9 (shore apron): a ground lot within this many lots of the sea with no other ground lot within `city_a2_apron_radius` stays open
## (0 = off); bare lots inside the waterfront band become promenade park.
@export var city_a2_apron_lots: int = 0
@export var city_a2_apron_radius: int = 2
## P1 rule 9: a one-lot park sliver between two streets is built on.
@export var city_a2_park_sliver: bool = false
## P1 rule 7 (A-107): the share of dense-core buildings that are low breaks (a roof under `city_a2_low_frac` of the median of the 3 x 3
## blocks of `city_a2_low_block` lots round them, the core being `city_a2_low_exclude` or more lots from water and parks) is steered
## into this band (x, y; 0 = off).
@export var city_a2_low_target: Vector2 = Vector2.ZERO
@export var city_a2_low_frac: float = 0.5
@export var city_a2_low_block: int = 8
@export var city_a2_low_exclude: int = 4
## Solace district layout (A-069 / A-070, designer 2026-10-21). Off in the script default (every other config and test keeps
## the A2 grid); the shipped config turns it on. On: inside the Solace territory the local street grid becomes one park, the
## buildings stand in blocks of `city_sol_block_lots` lots a side with a lawn gap of `city_sol_gap_lots` lots, heights are
## `city_sol_height_k` of the A2 Solace heights (never under `city_sol_min_floors` storeys), and the HQ plinth circle is cleared.
@export var city_sol_layout: bool = false
## Block side (lots), min..max.
@export var city_sol_block_lots: Vector2i = Vector2i(2, 3)
## Lawn lots between two blocks (at least).
@export var city_sol_gap_lots: int = 1
## The district's lattice of building blocks on its lawn (true), or none (false; designer 2026-11-23 "treat Solace park like
## NYC central park": one open park, only the HQ and the Site buildings stand in it).
@export var city_sol_park_blocks: bool = true
## Share of the A2 Solace building height a block keeps.
@export var city_sol_height_k: float = 0.5
## Least storeys of a Solace block (x NetrunArtUnits.floor_bu).
@export var city_sol_min_floors: int = 3
## The HQ plinth's outer radius (metres): no block reaches into this circle round the HQ centre.
@export var city_sol_plinth_r_m: float = 353.535
## PLINTH PAD (designer 2026-11-23, "make sure the solace platform does not get clipped"): the terrain round Solace's A2 HQ
## spot is level (its height there) within `x` lots (cover the plinth and the HQ's `city_a2_hq_jitter`) and blends back to
## the land over `y` lots; (0, 0) = no pad.
@export var city_sol_pad: Vector2 = Vector2.ZERO
## Lots between two path gates along the park edge, and the service lanes (curved, gate to gate).
@export var city_sol_gate_spacing: int = 8
@export var city_sol_lanes: int = 3
## Path routing: a lot's cost is 1 + wobble x its noise (more = more winding).
@export var city_sol_path_wobble: float = 1.6
## Path / lane widths (BU).
@export var city_sol_path_width_bu: float = 2.4
@export var city_sol_lane_width_bu: float = 4.0
## Ponds: count and radius range (lots).
@export var city_sol_ponds: int = 3
@export var city_sol_pond_r: Vector2 = Vector2(0.9, 1.4)
## The park outline's corner cutting passes and its wobble (lots).
@export var city_sol_outline_passes: int = 2
@export var city_sol_outline_wobble: float = 0.18
@export_group("Combat FX")
## ART-2 2C (ART_BIBLE v2 §3.20, round 18 binary_damage NOTES): a hit's 0/1 shards scale
## with the damage it deals: count = base + per_dmg x damage (at most max), glyph px =
## base + per_dmg x damage (at most max; px at text scale 1.0). A crit uses the max.
@export var fx_shard_base: int = 8
@export var fx_shard_per_dmg: float = 1.4
@export var fx_shard_max: int = 40
@export var fx_glyph_px_base: float = 18.0
@export var fx_glyph_px_per_dmg: float = 0.9
@export var fx_glyph_px_max: float = 38.0
## ART-2 2C (§3.15 H1 "the city reacts"): what the combat backdrop shows per Heat band,
## indexed COOL, NOTICED, FLAGGED, HUNTED, PURGE (PURGE = HUNTED's look for now): alarm
## beacons on side buildings, searchlights at the screen sides (sweeping away from the
## target), alarm beacons on the target, police light clusters, searchlights on the target.
@export var heat_city_side_beacons: PackedInt32Array = PackedInt32Array([0, 3, 0, 0, 0])
@export var heat_city_side_searchlights: PackedInt32Array = PackedInt32Array([0, 0, 2, 0, 0])
@export var heat_city_target_beacons: PackedInt32Array = PackedInt32Array([0, 0, 2, 0, 0])
@export var heat_city_police_lights: PackedInt32Array = PackedInt32Array([0, 0, 0, 13, 13])
@export var heat_city_target_searchlights: PackedInt32Array = PackedInt32Array([0, 0, 0, 2, 2])
## ART-0 audit B1 (ART_BIBLE v2 §3.15, §5.5; round 18-22 heat_glitch band table): the Heat
## glitch Options extra per band (COOL, NOTICED, FLAGGED, HUNTED, PURGE = HUNTED's): seconds
## between bursts, a burst's seconds, the chromatic tear bands and the macroblocks a burst
## throws at its peak. Each band adds to the one before; every burst is short and periodic.
@export var heat_glitch_period: PackedFloat32Array = PackedFloat32Array([3.2, 2.6, 2.0, 1.6, 1.6])
@export var heat_glitch_burst: PackedFloat32Array = PackedFloat32Array([0.08, 0.16, 0.26, 0.32, 0.32])
@export var heat_glitch_tears: PackedInt32Array = PackedInt32Array([0, 10, 12, 18, 18])
@export var heat_glitch_blocks: PackedInt32Array = PackedInt32Array([0, 0, 48, 96, 96])


## The N9 retired fields still written in a config .tres text (CORRUPTED no longer damages
## or drains; it is a RAM cost, ruling Q36). One error per field found.
static func retired_field_errors(tres_text: String) -> PackedStringArray:
	var errors := PackedStringArray()
	for field in RETIRED_FIELDS:
		for line in tres_text.split("\n"):
			if line.strip_edges().begins_with(field + " ="):
				errors.append("%s: retired by N9 (CORRUPTED is a RAM cost, ruling Q36); remove it from the config." % field)
				break
	return errors


func fx_shard_count(damage: int, crit: bool = false) -> int:
	if crit:
		return fx_shard_max
	return clampi(fx_shard_base + roundi(fx_shard_per_dmg * maxi(0, damage)), 1, fx_shard_max)


## ART-2 2C: the largest shard glyph (px at text scale 1.0) for a hit of `damage`.
func fx_glyph_px(damage: int, crit: bool = false) -> float:
	if crit:
		return fx_glyph_px_max
	return minf(fx_glyph_px_max, fx_glyph_px_base + fx_glyph_px_per_dmg * maxi(0, damage))


## The MAJOR Heat threshold levels, ascending (UI bands and poster marks).
func major_heat_levels() -> Array[int]:
	var out: Array[int] = []
	for t in heat_thresholds:
		if t != null and t.kind == RC.ThresholdKind.MAJOR:
			out.append(t.heat)
	out.sort()
	return out


## Where the Heat bands start, ascending (GDD 4.3): the MAJOR levels and the PURGE level.
## Below the first is COOL; then NOTICED, FLAGGED, HUNTED, PURGE.
func heat_band_levels() -> Array[int]:
	var out: Array[int] = []
	for t in heat_thresholds:
		if t != null and (t.kind == RC.ThresholdKind.MAJOR or t.kind == RC.ThresholdKind.PURGE):
			out.append(t.heat)
	out.sort()
	return out


## PG0 (one metre): `metres` in BU through the city's one scale (`content/config/city/city_scale.tres`). The city's height
## tables, setbacks, plinths, sunk depths and terrain relief (city_a2_heights, city_a2_setback_from, city_a2_sub_plinth_m,
## city_a2_sink_m, city_a2_foot_h, city_a2_mountain_h, city_a2_relief.x, city_a2_cliff, city_a2_max_build_h,
## city_sol_plinth_r_m) are metres.
func bu(metres: float) -> float:
	return metres * (load(CityScaleConfigData.CONFIG_PATH) as CityScaleConfigData).bu_per_m()


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	_validate_city_gen(errors)
	var last := 0
	var threshold_ids := {}
	for t in heat_thresholds:
		if t == null:
			continue
		if t.heat <= last:
			errors.append("Heat thresholds must be in ascending order.")
		last = t.heat
		# ANIM-R4 H5: the id keys the threshold's text for translation.
		if t.id == &"":
			errors.append("Heat threshold %d needs an id." % t.heat)
		elif threshold_ids.has(t.id):
			errors.append("Duplicate Heat threshold id %s." % t.id)
		threshold_ids[t.id] = true
	# ART-2 2C: the Heat city's counts are one per band (five bands).
	for arr in [heat_city_side_beacons, heat_city_side_searchlights, heat_city_target_beacons, heat_city_police_lights, heat_city_target_searchlights]:
		if arr.size() != 5:
			errors.append("Heat city counts need 5 entries (one per Heat band).")
	# ART-0 audit B1: the Heat glitch's table is one entry per band; a burst is shorter than its period.
	for arr in [heat_glitch_period, heat_glitch_burst, heat_glitch_tears, heat_glitch_blocks]:
		if arr.size() != 5:
			errors.append("Heat glitch values need 5 entries (one per Heat band).")
	if heat_glitch_period.size() == 5 and heat_glitch_burst.size() == 5:
		for b in 5:
			if heat_glitch_burst[b] <= 0.0 or heat_glitch_burst[b] >= heat_glitch_period[b]:
				errors.append("Heat glitch band %d: a burst must be > 0 and shorter than its period." % b)
	if fx_shard_base < 1 or fx_shard_max < fx_shard_base or fx_glyph_px_max < fx_glyph_px_base:
		errors.append("FX shard counts / glyph sizes out of order.")
	return errors


## NA-12: the numbers the planner city keeps from the grid generator.
func _validate_city_gen(errors: PackedStringArray) -> void:
	if city_gen_edge_lots < 0 or city_gen_coast_clear < 0:
		errors.append("city_gen_edge_lots and city_gen_coast_clear must be >= 0.")
	if city_gen_aim_step_deg <= 0.0 or city_gen_aim_step_deg > 360.0:
		errors.append("city_gen_aim_step_deg must be in (0, 360].")
	_validate_city_a2(errors)
	_validate_exploit_building(errors)


## CITY-A2: the planner city's numbers.
func _validate_city_a2(errors: PackedStringArray) -> void:
	if city_a2_metres_per_lot <= 0.0 or city_a2_raster_margin < 0 or city_a2_road_half_min <= 0.0 or city_a2_budget_s <= 0.0:
		errors.append("city_a2_metres_per_lot, city_a2_road_half_min and city_a2_budget_s must be > 0, city_a2_raster_margin >= 0.")
	for cls in city_a2_road_half_m:
		if float(city_a2_road_half_m[cls]) <= 0.0:
			errors.append("city_a2_road_half_m[%s] must be > 0." % cls)
	if city_a2_hq_jitter < 0.0 or city_a2_hq_tries < 0 or city_a2_hq_gap < 0 or city_a2_hq_search < 0:
		errors.append("city_a2_hq_jitter, city_a2_hq_tries, city_a2_hq_gap and city_a2_hq_search must be >= 0.")
	if city_a2_block_lots.x < 2 or city_a2_block_lots.x > city_a2_block_lots.y:
		errors.append("city_a2_block_lots must be 2 <= min <= max.")
	if city_sol_block_lots.x < 1 or city_sol_block_lots.x > city_sol_block_lots.y or city_sol_gap_lots < 1 or city_sol_height_k <= 0.0 \
			or city_sol_min_floors < 1 or city_sol_plinth_r_m < 0.0 or city_sol_gate_spacing < 2 or city_sol_lanes < 0 \
			or city_sol_ponds < 0 or city_sol_pond_r.x <= 0.0 or city_sol_pond_r.x > city_sol_pond_r.y or city_sol_outline_passes < 0:
		errors.append("city_sol_*: block 1 <= min <= max, gap >= 1, height_k > 0, min_floors >= 1, plinth_r >= 0, gate_spacing >= 2, lanes / ponds >= 0, pond_r 0 < min <= max.")
	if city_a2_merge_share < 0.0 or city_a2_merge_share > 1.0 or city_a2_corp_ink_share < 0.0 or city_a2_corp_ink_share > 1.0:
		errors.append("city_a2_merge_share and city_a2_corp_ink_share must be in [0, 1].")
	if city_a2_sub_share < 0.0 or city_a2_sub_share > 1.0 or city_a2_sub_inset < 0.0 or city_a2_sub_inset >= 0.25 or city_a2_sub_h_k <= 0.0:
		errors.append("city_a2_sub_share must be in [0, 1], city_a2_sub_inset in [0, 0.25), city_a2_sub_h_k > 0.")
	if city_a2_inset < 0.0 or city_a2_inset >= 0.5 or city_a2_setback.x < 0.0 or city_a2_setback.y <= 0.0 or city_a2_setback.y >= 1.0:
		errors.append("city_a2_inset must be in [0, 0.5), city_a2_setback x >= 0 and y in (0, 1).")
	if city_a2_taper.x <= 0.0 or city_a2_taper.x > city_a2_taper.y or city_a2_hq_rise < 0.0 or city_a2_hq_rise_lots <= 0.0:
		errors.append("city_a2_taper must be 0 < min <= max, city_a2_hq_rise >= 0, city_a2_hq_rise_lots > 0.")
	for k: StringName in [&"corp", &"old_core", &"sprawl"]:
		var h: Variant = city_a2_heights.get(k)
		if not (h is Vector2 and (h as Vector2).x > 0.0 and (h as Vector2).x <= (h as Vector2).y):
			errors.append("city_a2_heights %s must be a Vector2 0 < min <= max." % k)
	if not city_a2_traffic.has(&"local"):
		errors.append("city_a2_traffic needs a local entry.")
	if city_a2_land_blend < 0.0 or city_a2_land_blend > float(city_a2_raster_margin) or city_a2_max_build_h <= 0.0 \
			or city_a2_max_build_slope <= 0.0 or city_a2_sprawl_fade.x >= city_a2_sprawl_fade.y or city_a2_mountain_edge.y >= city_a2_mountain_edge.z:
		errors.append("city_a2_land_blend must be 0..city_a2_raster_margin, city_a2_max_build_h / _slope > 0, city_a2_sprawl_fade and city_a2_mountain_edge from < to.")
	if city_a2_hill_exag < 0.0 or city_a2_foot_h < 0.0 or city_a2_mountain_h < 0.0 or city_a2_land_margin < 0 or city_a2_land_step < 1:
		errors.append("city_a2_hill_exag, city_a2_foot_h, city_a2_mountain_h, city_a2_land_margin must be >= 0, city_a2_land_step >= 1.")
	for v: Vector2 in [city_a2_foot, city_a2_mountain, city_a2_mountain_shore, city_a2_beach]:
		if v.x < 0.0 or v.x >= v.y:
			errors.append("city_a2_foot, city_a2_mountain, city_a2_mountain_shore and city_a2_beach must be 0 <= from < to.")
			break
	if city_a2_noise_cells.x <= 0.0 or city_a2_noise_cells.y <= 0.0 or city_a2_noise_cells.z <= 0.0:
		errors.append("city_a2_noise_cells must be > 0.")


## EX-02 / EX-03: the exploit building numbers.
func _validate_exploit_building(errors: PackedStringArray) -> void:
	if exploit_building_reach_lots < 0 or exploit_building_start_reach_lots < 0:
		errors.append("exploit_building_reach_lots and exploit_building_start_reach_lots must be >= 0.")
	if exploit_building_lot_w_bu <= 0.0 or exploit_building_lot_d_bu <= 0.0 or exploit_building_clearance_bu < 0.0:
		errors.append("exploit_building_lot_w_bu and exploit_building_lot_d_bu must be > 0, exploit_building_clearance_bu >= 0.")
	if exploit_building_outside_layers < 1 or exploit_building_inside_layers < 3 or exploit_building_max_width < 3:
		errors.append("exploit_building_outside_layers must be >= 1, exploit_building_inside_layers >= 3, exploit_building_max_width >= 3.")

@export_group("Campaign B host (SC4a)")
## The B game host draws its dev strip (SEED text, SAVE / LOAD / RESTART FIGHT / LOG) on every screen at start when on. F2 toggles it
## (player view hides it; MENU and the HEAT / HQ / CREDITS numbers stay). Default OFF (DV1): seeded saves, restart and the log stay reachable via F2.
@export var b_dev_strip: bool = false