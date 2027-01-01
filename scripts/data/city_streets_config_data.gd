class_name CityStreetsConfigData
extends Resource
## PG3 (procgen S2, PROCGEN_REDESIGN 2.2, designer answers A-189): the numbers of the street graph and the blocks
## (CityStreets): the right-of-way table by class, the block size by land use (in cells: a cell is one block candidate,
## 60.6 m at plan 1:2), the alley / lane splits, the grid bearing, the slope limits and the hygiene sweeps. Read-only at
## runtime; the shipped values live in `content/config/city/city_streets.tres`.

const CONFIG_PATH := "res://content/config/city/city_streets.tres"
## Street classes, best first (the `class` byte of a graph edge indexes it).
const CLASSES: Array[StringName] = [&"motorway", &"arterial", &"collector", &"local", &"lane", &"service", &"stair"]
## The classes whose cells are K_STREET in the derived lot raster (motorway, arterial, collector: the network the raid, the netrun and BCityMap read; locals, lanes and service roads are bands inside the block cells).
const NETWORK_CLASSES: int = 3

@export_group("Scale")
## The city's one scale (`city_scale.tres`): a cell is `metres_per_lot x scale.plan_scale` metres.
@export var scale: CityScaleConfigData = null

@export_group("Right of way")
## Class -> Vector2 (least, most) right of way in metres; a street line draws its width from it by a per-line hash.
@export var row_m: Dictionary = {
	&"motorway": Vector2(40.0, 50.0), &"arterial": Vector2(25.0, 35.0), &"collector": Vector2(18.0, 22.0),
	&"local": Vector2(10.0, 14.0), &"lane": Vector2(4.0, 6.0), &"service": Vector2(3.0, 3.0), &"stair": Vector2(4.0, 6.0),
}
## Class -> sidewalk width (m, each side).
@export var sidewalk_m: Dictionary = {
	&"motorway": 0.0, &"arterial": 4.0, &"collector": 3.0, &"local": 2.5, &"lane": 0.0, &"service": 0.0, &"stair": 0.0,
}
## Classes drawn with a median.
@export var median_classes: PackedStringArray = PackedStringArray(["motorway", "arterial"])
## A2 road classes that are elevated (their corridor, with ramps, is the view's).
@export var elevated_a2: PackedStringArray = PackedStringArray(["ring", "motorway", "truck"])
## The collector skeleton: per A2 district a line grid with a seeded period (cells, least and most) and phase, crossing every land use
## of the district (the straight runs the netrun streets seat on); every `arterial_every`-th skeleton line is an arterial.
@export var collector_cells: Vector2i = Vector2i(4, 5)
## Every `arterial_every`-th collector line of a region is an arterial.
@export var arterial_every: int = 3

@export_group("Blocks")
## Land use -> Vector4i (long min, long max, short min, short max): the open cells between two street lines (1 cell = a
## 109 m block at plan 1:2; the doc's 80-120 m rows are met by one cell, the wider rows by more).
@export var block_cells: Dictionary = {
	&"cbd": Vector4i(1, 1, 1, 1), &"commercial": Vector4i(1, 1, 1, 1), &"mixed": Vector4i(1, 1, 1, 1),
	&"residential_mid": Vector4i(1, 2, 1, 1), &"residential_low": Vector4i(2, 3, 1, 1), &"informal": Vector4i(1, 1, 1, 1),
	&"industrial": Vector4i(3, 5, 2, 3), &"port": Vector4i(3, 5, 2, 3), &"civic": Vector4i(1, 2, 1, 1), &"transport": Vector4i(2, 3, 2, 2),
}
## Land use -> Vector2 (least, most) block area in m2: the band 90 % of the blocks of that use fall in.
@export var area_band_m2: Dictionary = {
	&"cbd": Vector2(2000.0, 20000.0), &"commercial": Vector2(2000.0, 20000.0), &"mixed": Vector2(2000.0, 20000.0),
	&"residential_mid": Vector2(2000.0, 30000.0), &"residential_low": Vector2(3000.0, 60000.0), &"informal": Vector2(700.0, 8000.0),
	&"industrial": Vector2(5000.0, 160000.0), &"port": Vector2(5000.0, 160000.0), &"civic": Vector2(2000.0, 30000.0),
	&"transport": Vector2(4000.0, 90000.0),
}
## Land use -> number of lane splits (1 = one lane through the block, 2 = a cross): informal 30-60 m blocks.
@export var lane_split_uses: Dictionary = {&"informal": 2}
## The old core (the Cell's territory, cbd land): one lane split, and the grid bearing below.
@export var old_core_splits: int = 1
@export var old_core_deg: Vector2 = Vector2(10.0, 20.0)
## Alleys: these uses' blocks deeper than `alley_min_depth_m` get a rear lane down the middle on `alley_share` of blocks.
@export var alley_uses: PackedStringArray = PackedStringArray(["residential_mid", "commercial"])
@export var alley_share: float = 0.4
@export var alley_min_depth_m: float = 70.0
## Industrial / port blocks get a service road loop (a band this far inside each side).
@export var service_loop_uses: PackedStringArray = PackedStringArray(["industrial", "port"])
@export var service_inset_m: float = 12.0

@export_group("Bearing")
## Land use -> Vector2 (least, most) bearing in degrees; the sign is drawn per region. The old core has `old_core_deg`.
@export var rotation_deg: Dictionary = {&"residential_low": Vector2(0.0, 8.0), &"residential_mid": Vector2(0.0, 6.0), &"informal": Vector2(5.0, 15.0)}
## The warp of a rotated region ramps in over this many cells from its edge (so the borders stay on the lattice).
@export var warp_ramp_cells: float = 8.0
## The warp's largest gradient (the polygons stay simple while it is below 1).
@export var warp_max_gradient: float = 0.5

@export_group("Slope")
## A local street steeper than this (rise / run) is a stair street.
@export var local_slope_max: float = 0.12
## A cell steeper than this is open land (no block).
@export var open_slope: float = 0.25

@export_group("Hygiene")
@export var dead_end_sweeps: int = 4
## An island is joined to the network by a street at most this many cells long, else dropped.
@export var join_max_cells: int = 14
## A Site has a street within this many cells (the dead-end sweep keeps them).
@export var site_reach: int = 2
## DENSE4 (designer A-223.7): a collector or local street cell that runs parallel beside an elevated (motorway-class) road cell, with
## street cells on both its flanks, is dropped: the deck's own road lot already takes the width, and a second street line one lot
## away left a 2-3 lot wide dark strip between the deck and the first row of blocks. The cell becomes open block ground.
@export var deck_frontage_clear: bool = false
## DENSE5: `deck_frontage_clear` leaves the street cells within this many cells of a Site alone (the Site's street run keeps its frontage:
## the plate-parity street pose, a 16 x 16 lot square round the Site nearest an HQ, reads its storefronts). 0 = no protection.
@export var deck_frontage_site_keep: int = 8
## DENSE6 (designer 2026-11-21): the share (0..1) of the collector skeleton's lines (a line = one district, axis and index; whole lines,
## so the network stays connected) that run as a narrow local street, a band inside the block cells, instead of a whole street lot. Arterials,
## A2 plan roads, motorways and the region's own local lines are untouched. 0 = every collector line is a whole lot (the base).
@export_range(0.0, 1.0) var collector_band_share: float = 0.0
## COV1 (designer 2026-11-23, coverage-first city): a local street cell that runs parallel beside another street line one cell away (a
## street cell on one side across it, street cells on both its flanks along it) is dropped, row order, so of two adjacent parallel lines
## the first goes: the half cells between two street centres held no block and stayed a flat strip. Cells within
## `deck_frontage_site_keep` of a Site stay. false = the streets before.
@export var parallel_local_clear: bool = false


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if deck_frontage_site_keep < 0:
		out.append("City streets: deck_frontage_site_keep must be 0 or more.")
	if collector_band_share < 0.0 or collector_band_share > 1.0:
		out.append("City streets: collector_band_share must be in 0..1.")
	for c: StringName in CLASSES:
		if not row_m.has(c) or not sidewalk_m.has(c):
			out.append("City streets: class %s needs a row and a sidewalk." % c)
		else:
			var r: Vector2 = row_m[c]
			if r.x <= 0.0 or r.y < r.x:
				out.append("City streets: row_m %s needs 0 < least <= most." % c)
	for u: StringName in CityZonesConfigData.LAND_USES:
		if u == &"water" or u == &"park":
			continue
		if not block_cells.has(u) or not area_band_m2.has(u):
			out.append("City streets: no block row for %s." % u)
			continue
		var b: Vector4i = block_cells[u]
		if b.x < 1 or b.y < b.x or b.z < 1 or b.w < b.z:
			out.append("City streets: block_cells %s needs 1 <= min <= max." % u)
		var a: Vector2 = area_band_m2[u]
		if a.x <= 0.0 or a.y < a.x:
			out.append("City streets: area band %s needs 0 < least <= most." % u)
	if alley_share < 0.0 or alley_share > 1.0:
		out.append("City streets: alley_share is a share.")
	if collector_cells.x < 2 or collector_cells.y < collector_cells.x or arterial_every < 1 or local_slope_max <= 0.0 or open_slope <= 0.0 or warp_max_gradient <= 0.0 or warp_max_gradient >= 1.0:
		out.append("City streets: collector_cells, the slopes and the warp gradient need valid values.")
	if scale == null:
		out.append("City streets: no scale config.")
	return out
