class_name CityDensityConfigData
extends Resource
## PG2 (procgen S3, PROCGEN_REDESIGN 2.3, designer answers A-189): the numbers of the density field (CityDensityField):
## floor-area ratio by land use, the Clark gradient, the transit and waterfront bands, coverage, storey and peak tables,
## the corporations' tower bias, and the render seam (`height_bu_per_m`). Read-only at runtime; the shipped values live in
## `content/config/city/city_density.tres`. Heights are metres; `height_bu_per_m` is the one place metres turn into BU.

const CONFIG_PATH := "res://content/config/city/city_density.tres"

@export_group("Floor-area ratio")
## FAR band per land use: Vector2 (lo, hi). A cell's `far_base` is hi x the pull (the gradient), never under lo.
@export var far_band: Dictionary = {
	&"cbd": Vector2(8.0, 15.0),
	&"commercial": Vector2(4.0, 7.0),
	&"mixed": Vector2(3.0, 5.0),
	&"residential_mid": Vector2(1.5, 3.0),
	&"residential_low": Vector2(0.3, 0.8),
	&"informal": Vector2(1.5, 2.5),
	&"industrial": Vector2(0.5, 1.2),
	&"port": Vector2(0.3, 0.3),
	&"civic": Vector2(0.5, 1.0),
	&"transport": Vector2(0.3, 0.3),
}
## Clark's law: the pull is exp(-k x distance_km). The old city's k, and each corporation's HQ k and tower bias
## (`far_mul` on its territory and precinct, `peak_k` the tallest-to-mean ratio in its HQ precinct, `night` its night bias).
@export var centre_k: float = 0.12
@export var corp_table: Dictionary = {
	&"orbital": {"k": 0.25, "far_mul": 1.3, "peak_k": 3.5, "night": 1.0},
	&"halcyon": {"k": 0.18, "far_mul": 1.1, "peak_k": 3.0, "night": 0.9},
	&"solace": {"k": 0.14, "far_mul": 0.9, "peak_k": 2.2, "night": 0.8},
	&"meridian": {"k": 0.08, "far_mul": 0.8, "peak_k": 1.8, "night": 0.8},
}
## Transit bump: within `transit_near_m` of a station FAR x `transit_k`, fading to 1 at `transit_far_m`.
@export var transit_near_m: float = 400.0
@export var transit_far_m: float = 800.0
@export var transit_k: float = 1.4

@export_group("Waterfront")
## The first block from the sea: FAR x `shore_far_k`, coverage `shore_coverage`; the next `shore_step_blocks` blocks
## FAR x `step_far_k`; a river keeps frontage at `river_far_k` within `river_reach_blocks`.
@export var shore_far_k: float = 0.5
@export var shore_coverage: float = 0.3
@export var shore_step_blocks: int = 2
@export var step_far_k: float = 0.7
@export var river_far_k: float = 0.8
@export var river_reach_blocks: int = 1

@export_group("Slope and cap")
## FAR x (1 - smoothstep(slope_from, slope_to, slope)); slope in height per height (the terrain's).
@export var slope_from: float = 0.10
@export var slope_to: float = 0.25
## Nothing over this many metres (today's 42 BU city cap, read in metres).
@export var max_build_h_m: float = 400.0

@export_group("Smoothing")
## A 3x3 block box blur (land cells), then block-scale value noise of +-`noise_amp` over lattice cells of `noise_cell` blocks.
@export var blur_passes: int = 1
@export var noise_amp: float = 0.15
@export var noise_cell: int = 3
## The coarse grid for the far LOD / the map's hotmap read: one sample per this many blocks.
@export var coarse_step: int = 4

@export_group("Height from FAR")
## Site coverage by land use (0-1).
@export var coverage: Dictionary = {
	&"cbd": 0.45, &"commercial": 0.6, &"mixed": 0.65, &"residential_mid": 0.6, &"residential_low": 0.35,
	&"informal": 0.85, &"industrial": 0.5, &"port": 0.4, &"civic": 0.4, &"transport": 0.4,
}
## Storey height in metres by land use (mean_h_m = far / coverage x storey).
@export var storey_m: Dictionary = {
	&"cbd": 3.6, &"commercial": 3.6, &"mixed": 3.2, &"residential_mid": 3.0, &"residential_low": 3.0,
	&"informal": 2.8, &"industrial": 6.0, &"port": 6.0, &"civic": 4.5, &"transport": 5.0,
}
## The tallest building to the mean (max_h_m = mean_h_m x peak_k).
@export var peak_k: Dictionary = {
	&"cbd": 3.0, &"commercial": 2.2, &"mixed": 2.0, &"residential_mid": 1.6, &"residential_low": 1.6,
	&"informal": 1.4, &"industrial": 1.3, &"port": 1.3, &"civic": 1.6, &"transport": 1.3,
}
## The share of parcels a tower is allowed at the land use's top FAR (scaled by far / far hi).
@export var tower_share: Dictionary = {
	&"cbd": 0.25, &"commercial": 0.10, &"mixed": 0.05, &"residential_mid": 0.02, &"residential_low": 0.0,
	&"informal": 0.0, &"industrial": 0.0, &"port": 0.0, &"civic": 0.05, &"transport": 0.0,
}
## The campus precinct: coverage of the blocks round the HQ rect (the HQ rect itself is 0: plaza and the authored landmark).
@export var campus_coverage: float = 0.3

@export_group("Retail and night")
## Share of arterial / collector frontage with ground-floor retail, by land use (the faces arrive with S2: until then the cell's
## value), and the night activity by land use (x the corp's night bias).
@export var retail_front: Dictionary = {
	&"cbd": 0.9, &"commercial": 0.9, &"mixed": 0.6, &"residential_mid": 0.25, &"residential_low": 0.0,
	&"informal": 0.5, &"industrial": 0.0, &"port": 0.0, &"civic": 0.3, &"transport": 0.2,
}
@export var night_k: Dictionary = {
	&"cbd": 0.6, &"commercial": 1.0, &"mixed": 0.8, &"residential_mid": 0.5, &"residential_low": 0.4,
	&"informal": 0.5, &"industrial": 0.3, &"port": 0.3, &"civic": 0.4, &"transport": 0.5,
}

@export_group("Render seam (switch pg_heights_from_field)")
## PG0: the city's one scale (`city_scale.tres`): field heights (metres) turn into BU through `scale.bu_per_m()` (0.6). With no
## scale set the legacy `height_bu_per_m` is read.
@export var scale: CityScaleConfigData = null
@export var height_bu_per_m: float = 0.0989


## BU per metre of field height: the stack's metre (PG5 `CityScaleConfigData.stack_bu_per_m`: field heights are the stack's buildings'
## heights; PG5b: times the plate's vertical scale, `CityScaleConfigData.stack_height_bu_per_m`), else `height_bu_per_m`.
func bu_per_m() -> float:
	return scale.stack_height_bu_per_m() if scale != null else height_bu_per_m
## A building's height is mean x lerp(`h_low_k`, peak_k, u ^ `h_pow`) for its draw u: most stand near the mean, a few reach the peak.
@export var h_low_k: float = 0.6
@export var h_pow: float = 3.0
## The least drawn height (BU).
@export var min_h_bu: float = 1.2


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for u: StringName in CityZonesConfigData.LAND_USES:
		if u == &"water" or u == &"park":
			continue
		for tbl: Dictionary in [far_band, coverage, storey_m, peak_k, tower_share, retail_front, night_k]:
			if not tbl.has(u):
				out.append("City density: a table has no row for %s." % u)
		var b: Vector2 = far_band.get(u, Vector2.ZERO)
		if b.x <= 0.0 or b.y < b.x:
			out.append("City density: far_band %s needs 0 < lo <= hi." % u)
		if float(coverage.get(u, 0.0)) <= 0.0 or float(coverage.get(u, 0.0)) > 1.0 or float(storey_m.get(u, 0.0)) <= 0.0 \
				or float(peak_k.get(u, 0.0)) < 1.0:
			out.append("City density: %s needs coverage in (0, 1], storey above 0, peak_k at least 1." % u)
	for id: Variant in corp_table:
		var row: Dictionary = corp_table[id]
		if float(row.get("k", -1.0)) < 0.0 or float(row.get("far_mul", 0.0)) <= 0.0 or float(row.get("peak_k", 0.0)) < 1.0:
			out.append("City density: corp_table %s needs k >= 0, far_mul > 0, peak_k >= 1." % id)
	if centre_k < 0.0 or transit_near_m <= 0.0 or transit_far_m <= transit_near_m or transit_k < 1.0:
		out.append("City density: the gradient and transit bands are out of order.")
	if shore_far_k <= 0.0 or step_far_k <= 0.0 or river_far_k <= 0.0 or shore_coverage <= 0.0 or shore_coverage > 1.0:
		out.append("City density: the waterfront factors must be above 0 (coverage 0-1).")
	if shore_step_blocks < 0 or river_reach_blocks < 0 or slope_from < 0.0 or slope_to <= slope_from or max_build_h_m <= 0.0:
		out.append("City density: waterfront, slope and cap numbers are out of range.")
	if blur_passes < 0 or noise_amp < 0.0 or noise_amp >= 1.0 or noise_cell < 1 or coarse_step < 1:
		out.append("City density: smoothing numbers are out of range.")
	if campus_coverage <= 0.0 or campus_coverage > 1.0:
		out.append("City density: campus_coverage must be in (0, 1].")
	if bu_per_m() <= 0.0 or h_low_k <= 0.0 or h_pow <= 0.0 or min_h_bu <= 0.0:
		out.append("City density: the render seam numbers must be above 0.")
	return out
