class_name CityZonesConfigData
extends Resource
## PG2 (procgen S1, PROCGEN_REDESIGN 2.1, designer answers A-189): the numbers of the zone map (CityZoneMap): the land-use
## distance thresholds, the HQ precinct size, and the use-mix table. Read-only at runtime; the shipped values live in
## `content/config/city/city_zones.tres`. Lengths are metres of the A2 plan (a raster lot is `city_a2_metres_per_lot`
## plan metres; slice 0 (one metre) re-reads them through `plan_distance_k`).

const CONFIG_PATH := "res://content/config/city/city_zones.tres"
## The land uses, in `land_use` byte order (CityZoneMap.LAND_USES mirrors it).
const LAND_USES: Array[StringName] = [&"water", &"park", &"cbd", &"commercial", &"mixed", &"residential_mid", &"residential_low",
		&"informal", &"industrial", &"port", &"civic", &"transport"]

@export_group("Scale")
## A block's world size (metres; option B: the plan at 1:2, A2 lot 121.2 m x 0.5). Informational in slice 2 (the raster cell
## stays the block candidate); slice 0 derives `lot_bu` from it.
@export var block_m: float = 60.6
## Plan metres per metre of distance rule: 1.0 reads the thresholds below in A2 plan metres (slice 2). Slice 0 sets it to
## the plan scale when the rules are written in world metres.
@export var plan_distance_k: float = 1.0

@export_group("Land use by distance")
## Within this many metres of the old-city centre a land cell is `cbd`.
@export var cbd_r_m: float = 600.0
## ... or of a corp HQ rect.
@export var cbd_hq_r_m: float = 600.0
## Within this walk (m) of a rail / metro / hub station a cell is at least `mixed` (the 6-minute walk).
@export var station_r_m: float = 500.0
## A cell within this many blocks (4-neighbour steps) of a road of `commercial_road_classes` is `commercial` frontage.
@export var arterial_depth_blocks: int = 1
## The A2 road classes that give commercial frontage.
@export var commercial_road_classes: PackedStringArray = PackedStringArray(["arterial"])
## Residential past this distance (m) from the old-city centre grades to `residential_low` (the outer ring).
@export var low_from_m: float = 5500.0
## The A2 neighbourhood kinds that are `industrial` / `informal` land whatever the polygons say.
@export var industrial_kinds: PackedStringArray = PackedStringArray(["industrial"])
@export var informal_kinds: PackedStringArray = PackedStringArray(["informal"])
## The A2 station kinds that count as a station for the `transit` walk, and the walk (m) the field is kept up to (past it
## the cell reads `transit_cap_m`).
@export var station_kinds: PackedStringArray = PackedStringArray(["rail", "metro", "hub"])
@export var transit_cap_m: float = 2000.0
## The A2 neighbourhood kinds whose residential land is `residential_low`.
@export var low_kinds: PackedStringArray = PackedStringArray(["suburb"])

@export_group("HQ precinct")
## A corp's HQ precinct reaches this many blocks (min and max, inclusive; seeded per corp) past its HQ rect: `cbd` land
## with plaza frontage, the only place campus massing is allowed (designer A-189).
@export var precinct_blocks_min: int = 2
@export var precinct_blocks_max: int = 3

@export_group("Use mix")
## Floor-area shares per land use: Vector4 (office, retail, residential, industrial), summing to 1 (park / water: zero).
@export var use_mix: Dictionary = {
	&"cbd": Vector4(0.65, 0.10, 0.25, 0.0),
	&"commercial": Vector4(0.35, 0.25, 0.40, 0.0),
	&"mixed": Vector4(0.20, 0.15, 0.65, 0.0),
	&"residential_mid": Vector4(0.03, 0.07, 0.90, 0.0),
	&"residential_low": Vector4(0.02, 0.08, 0.90, 0.0),
	&"informal": Vector4(0.0, 0.10, 0.90, 0.0),
	&"industrial": Vector4(0.10, 0.0, 0.0, 0.90),
	&"port": Vector4(0.0, 0.0, 0.0, 1.0),
	&"civic": Vector4(0.70, 0.20, 0.10, 0.0),
	&"transport": Vector4(0.30, 0.30, 0.0, 0.40),
}


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if block_m <= 0.0 or plan_distance_k <= 0.0:
		out.append("City zones: block_m and plan_distance_k must be above 0.")
	if cbd_r_m <= 0.0 or cbd_hq_r_m <= 0.0 or station_r_m <= 0.0 or low_from_m <= 0.0:
		out.append("City zones: the distance thresholds must be above 0.")
	if arterial_depth_blocks < 0:
		out.append("City zones: arterial_depth_blocks must be at least 0.")
	if precinct_blocks_min < 1 or precinct_blocks_max < precinct_blocks_min:
		out.append("City zones: the precinct blocks need 1 <= min <= max.")
	for u: StringName in LAND_USES:
		if u == &"water" or u == &"park":
			continue
		if not use_mix.has(u):
			out.append("City zones: use_mix has no row for %s." % u)
			continue
		var v: Vector4 = use_mix[u]
		if absf(v.x + v.y + v.z + v.w - 1.0) > 0.001 or v.x < 0.0 or v.y < 0.0 or v.z < 0.0 or v.w < 0.0:
			out.append("City zones: use_mix %s must be non-negative and sum to 1." % u)
	return out
