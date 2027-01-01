class_name CityUndergroundConfigData
extends Resource
## PG8a (procgen S8, PROCGEN_REDESIGN 2.8, designer A-195): the numbers of the underground planner (Underground): the
## depth bands and sizes of every stratum under a street edge, in METRES (the planner turns them into BU through the one
## metre seam, BCityMap.m_per_bu). Read-only at runtime; the shipped values live in `content/config/city_underground.tres`.
## Cross-section (across the street, y; the street lot is one lot wide): the carriageway is `carriageway_frac` of the lot
## around the centre, the rest of the street lot is the two sidewalks, the frontage lot (one lot) lies beyond the frontage
## sidewalk. Depths (z) are metres below grade.

const CONFIG_PATH := "res://content/config/city_underground.tres"

## Off = the planner is not asked: rooms keep the BCityConfigData depths (the rules guard's baseline).
@export var enabled: bool = true

@export_group("Cross-section")
## The carriageway's share of the street lot's width (centre), 0 < f < 1.
@export var carriageway_frac: float = 0.6
## The storm drain's share of a sidewalk's width, at the kerb.
@export var storm_frac: float = 0.5

@export_group("Utilities and sewer")
## Duct bank under the sidewalks: top and bottom (m).
@export var duct_top_m: float = 0.5
@export var duct_bottom_m: float = 1.7
## Storm drain under the kerb: top and bottom (m).
@export var storm_top_m: float = 2.0
@export var storm_bottom_m: float = 3.4
## Sewer main under the carriageway centre: top (m), diameter (m), width (m).
@export var sewer_top_m: float = 2.0
@export var sewer_d_m: float = 2.4
@export var sewer_w_m: float = 2.4
## Utility gallery under the carriageway (a room volume): top and bottom (m).
@export var gallery_top_m: float = 4.8
@export var gallery_bottom_m: float = 6.6

@export_group("Metro and deep service level")
## Metro box under a rail tunnel lot (a room volume): top and bottom (m); a station lot's box is the whole street lot wide.
@export var metro_top_m: float = 4.8
@export var metro_bottom_m: float = 12.5
## The deep service corridor under the carriageway where no metro runs, and the same level (tunnel / corridor) where one does.
@export var deep_top_m: float = 7.0
@export var deep_bottom_m: float = 14.0
@export var deep_below_metro_top_m: float = 13.0
@export var deep_below_metro_bottom_m: float = 18.0

@export_group("Frontage")
## Basements: top (m), one level (m), levels = min_levels + floors / floors_per_level (+ a seeded extra level), capped.
@export var basement_top_m: float = 1.0
@export var level_m: float = 3.6
@export var basement_min_levels: int = 2
@export var basement_max_levels: int = 4
@export var floors_per_level: int = 12
## Open land (a plaza or park lot): an undercroft service level, its levels (of `level_m`, from `basement_top_m`).
@export var undercroft_levels: int = 2
## A frontage taller than this (BU) is the CBD: its sidewalk gets a service corridor (top and bottom, m).
@export var cbd_top_bu: float = 20.0
@export var sidewalk_service_top_m: float = 3.8
@export var sidewalk_service_bottom_m: float = 6.5
## Under a corp HQ precinct lot: the data vault (top and bottom, m).
@export var vault_top_m: float = 16.0
@export var vault_bottom_m: float = 22.0
## The least height (m) of a room box: the frame rule re-seats a room whose box would be cut thinner.
@export var room_min_m: float = 1.0

@export_group("Ground")
## Fill from grade to this depth (m); the water table's depth (m) and band thickness (m); where rock starts (m); the
## section's bottom (m). Water and rock are jittered by +- `jitter_m` per edge from the edge's sub-seed.
@export var fill_m: float = 1.0
@export var water_table_m: float = 9.0
@export var water_thickness_m: float = 0.6
@export var rock_top_m: float = 20.0
@export var bottom_m: float = 30.0
@export var jitter_m: float = 1.0


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if carriageway_frac <= 0.0 or carriageway_frac >= 1.0 or storm_frac <= 0.0 or storm_frac > 1.0:
		out.append("City underground: carriageway_frac in (0, 1) and storm_frac in (0, 1] are needed.")
	for pair: Array in [[duct_top_m, duct_bottom_m, "duct"], [storm_top_m, storm_bottom_m, "storm"], [gallery_top_m, gallery_bottom_m, "gallery"],
			[metro_top_m, metro_bottom_m, "metro"], [deep_top_m, deep_bottom_m, "deep"],
			[deep_below_metro_top_m, deep_below_metro_bottom_m, "deep below metro"],
			[sidewalk_service_top_m, sidewalk_service_bottom_m, "sidewalk service"], [vault_top_m, vault_bottom_m, "vault"]]:
		if float(pair[0]) < 0.0 or float(pair[1]) <= float(pair[0]):
			out.append("City underground: %s needs 0 <= top < bottom." % pair[2])
	if sewer_d_m <= 0.0 or sewer_w_m <= 0.0 or sewer_top_m < 0.0 or sewer_top_m + sewer_d_m > gallery_top_m:
		out.append("City underground: the sewer main must end above the utility gallery.")
	if gallery_bottom_m > metro_bottom_m or metro_top_m < sewer_top_m + sewer_d_m or metro_bottom_m > deep_below_metro_top_m \
			or gallery_bottom_m > deep_top_m:
		out.append("City underground: the carriageway levels (sewer, gallery / metro, deep level) must stack without overlap.")
	if level_m <= 0.0 or basement_min_levels < 1 or basement_max_levels < basement_min_levels or floors_per_level < 1 or undercroft_levels < 1:
		out.append("City underground: basement levels need level_m > 0, 1 <= min <= max, floors_per_level >= 1.")
	if basement_top_m < 0.0 or basement_top_m + float(basement_max_levels) * level_m > vault_top_m \
			or basement_top_m + float(undercroft_levels) * level_m > vault_top_m:
		out.append("City underground: the deepest basement must end above the data vault.")
	if room_min_m <= 0.0 or gallery_top_m + room_min_m > gallery_bottom_m or basement_top_m + room_min_m > basement_top_m + level_m:
		out.append("City underground: room_min_m must fit in a gallery and a basement level.")
	if fill_m < 0.0 or water_thickness_m <= 0.0 or jitter_m < 0.0 or rock_top_m <= fill_m or bottom_m <= vault_bottom_m or bottom_m <= rock_top_m:
		out.append("City underground: ground bands need 0 <= fill < rock_top < bottom (below the vault).")
	return out
