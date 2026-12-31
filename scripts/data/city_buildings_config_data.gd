class_name CityBuildingsConfigData
extends Resource
## PG4 (procgen S5, PROCGEN_REDESIGN 2.5, designer answers A-189): the numbers of the building stage (CityBuildings): the height
## spread and the block floor-area budget, storey heights, the type thresholds, footprint depth and setbacks, massing (podium,
## tower, second setback), basements and age. Everything is metres. Read-only at runtime; the shipped values live in
## `content/config/city/city_buildings.tres`.

const CONFIG_PATH := "res://content/config/city/city_buildings.tres"
## The use classes of a parcel (the zone map's use mix: office, retail, residential, industrial).
const USES: Array[StringName] = [&"office", &"retail", &"residential", &"industrial"]
## The building types (CityBuildings.type indexes it).
const TYPES: Array[StringName] = [&"rowhouse", &"walkup", &"res_slab", &"res_tower", &"office_slab", &"office_tower", &"corp_tower",
	&"retail_box", &"warehouse", &"factory", &"civic", &"shed"]

@export_group("Height and budget")
## Land use -> sigma of the log-normal height draw around the block's mean height.
@export var height_sigma: Dictionary = {
	&"cbd": 0.55, &"commercial": 0.45, &"mixed": 0.4, &"residential_mid": 0.3, &"residential_low": 0.25, &"informal": 0.2,
	&"industrial": 0.25, &"port": 0.25, &"civic": 0.3, &"transport": 0.25,
}
## The assembled tower parcel draws from [tower_lo, 1.0] x the block's max height.
@export var tower_lo: float = 0.6
## Heights are scaled to the block's floor-area target this many passes (re-rounded to whole storeys each time).
@export var budget_passes: int = 2

@export_group("Tower heights (A-206)")
## PG4q: a corp tower (an HQ precinct parcel) draws its height from this range (m): the old corp range of the lot city (101 to 424).
@export var corp_tower_range_m: Vector2 = Vector2(101.0, 424.0)
## The old corp ranges by corporation territory (m; `city_a2_heights` of the lot city): a campus tower, and an assembled tower site inside
## that corporation's territory, draws from the territory's range; a campus in a territory without a row from `corp_tower_range_m`.
@export var corp_ranges_m: Dictionary = {
	&"halcyon": Vector2(101.01, 282.828), &"meridian": Vector2(50.505, 141.414), &"orbital": Vector2(161.616, 424.242), &"solace": Vector2(121.212, 343.434),
}
## An assembled tower site draws from [tower_lo, 1] x min(this cap by use class, tower_boost x the block's max height).
@export var tower_cap_m: Dictionary = {&"office": 250.0, &"retail": 250.0, &"residential": 200.0}
@export var tower_boost: float = 2.0
## The old city's x1.9 spike on about 6 % of tower lots, the rise near an HQ (x hq_rise_k at the HQ, 1 from hq_rise_m on) and a small
## landmark spike on an assembled tower site.
@export var spike_share: float = 0.06
@export var spike_k: float = 1.9
@export var hq_rise_k: float = 1.2
@export var hq_rise_m: float = 1090.0
@export var landmark_share: float = 0.01
@export var landmark_k: float = 1.5
## The tallest building (m).
@export var tower_h_max_m: float = 450.0
## Type -> slenderness (height to the least footprint side) of a tower; any other type keeps `slender_max`.
@export var slender_by_type: Dictionary = {&"corp_tower": 14.0, &"office_tower": 11.0, &"res_tower": 9.0}

@export_group("Storeys")
## Use class -> storey height (m), and the ground storey (m); a retail ground storey is `retail_ground_m`.
@export var storey_m: Dictionary = {&"office": 3.9, &"retail": 5.0, &"residential": 3.0, &"industrial": 6.0}
@export var ground_m: Dictionary = {&"office": 5.0, &"retail": 5.0, &"residential": 3.0, &"industrial": 6.0}
@export var retail_ground_m: float = 4.5
@export var corp_storey_m: float = 4.2
@export var corp_ground_m: float = 8.0
## The crown (parapet) above the last storey.
@export var crown_m: float = 1.0

@export_group("Type")
## Corp tower: in a corp precinct from this height; office tower from `office_tower_h_m`; residential tower from `res_tower_h_m`;
## residential slab at this frontage and height; rowhouse at most this many storeys and this frontage; walk-up up to `walkup_storeys`.
@export var corp_tower_h_m: float = 60.0
@export var office_tower_h_m: float = 40.0
@export var res_tower_h_m: float = 36.0
@export var res_slab_frontage_m: float = 30.0
@export var res_slab_h_m: float = 15.0
@export var rowhouse_storeys: int = 3
@export var rowhouse_frontage_m: float = 9.0
@export var walkup_storeys: int = 7
## Industrial: a shed under `shed_h_m`, a warehouse under `warehouse_h_m`, else a factory.
@export var shed_h_m: float = 7.0
@export var warehouse_h_m: float = 14.0
## A retail box: at most this many storeys at this frontage.
@export var retail_box_storeys: int = 2
@export var retail_box_frontage_m: float = 20.0

@export_group("Footprint and massing")
## The deepest habitable floorplate (m), for a tower floorplate, and the front setback by land use (m).
@export var habitable_depth_m: float = 17.0
@export var tower_depth_m: float = 32.0
@export var front_setback_m: Dictionary = {
	&"cbd": 0.0, &"commercial": 0.0, &"mixed": 0.0, &"residential_mid": 1.5, &"residential_low": 4.0, &"informal": 0.0,
	&"industrial": 12.0, &"port": 12.0, &"civic": 3.0, &"transport": 3.0,
}
## Side yards (m) on each side of a detached land use (residential_low); 0 elsewhere (party walls).
@export var side_yard_m: Dictionary = {&"residential_low": 2.0, &"industrial": 8.0, &"port": 8.0}
## Tower slenderness (height to the least footprint side) and the least footprint side (m).
@export var slender_max: float = 7.0
@export var min_footprint_m: float = 4.0
## A building over `podium_trigger_h_m` on a street under `street_wide_m` wide takes a podium of `podium_m` (least, most) and a
## tower set back `tower_setback_m` (least, most); an office / corp tower takes a second setback at `second_at` of its height by
## `second_p` for `second_inset_m`.
@export var podium_trigger_h_m: float = 25.0
@export var street_wide_m: float = 30.0
@export var podium_m: Vector2 = Vector2(20.0, 25.0)
@export var tower_setback_m: Vector2 = Vector2(3.0, 6.0)
@export var second_p: float = 0.4
@export var second_at: float = 0.667
@export var second_inset_m: float = 3.0

@export_group("Basements and age")
## Type -> Vector2i (least, most) basement levels of 3.5 m.
@export var basements: Dictionary = {
	&"rowhouse": Vector2i(0, 1), &"walkup": Vector2i(0, 1), &"res_slab": Vector2i(1, 2), &"res_tower": Vector2i(1, 3), &"office_slab": Vector2i(1, 2),
	&"office_tower": Vector2i(1, 3), &"corp_tower": Vector2i(3, 4), &"retail_box": Vector2i(0, 1), &"warehouse": Vector2i(0, 0),
	&"factory": Vector2i(0, 0), &"civic": Vector2i(0, 1), &"shed": Vector2i(0, 0),
}
## Land use -> Vector2 (old, new) age band 0-1; a corp precinct is `corp_age`, the old core `core_age`.
@export var age_band: Dictionary = {
	&"cbd": Vector2(0.6, 1.0), &"commercial": Vector2(0.4, 0.8), &"mixed": Vector2(0.3, 0.7), &"residential_mid": Vector2(0.3, 0.7),
	&"residential_low": Vector2(0.3, 0.7), &"informal": Vector2(0.3, 0.6), &"industrial": Vector2(0.2, 0.6), &"port": Vector2(0.2, 0.6),
	&"civic": Vector2(0.4, 0.8), &"transport": Vector2(0.4, 0.8),
}
@export var corp_age: Vector2 = Vector2(0.9, 1.0)
@export var core_age: Vector2 = Vector2(0.1, 0.4)
## Ground-floor retail: lanes and local faces take this share of the density field's retail_front (arterial / collector faces take all of it).
@export var local_retail_k: float = 0.5

@export_group("Underground building (PG4s)")
## A Site whose lot has no surface building within the bid reach gets an underground building: no storeys above ground, this many
## basement levels (least, most; levels are `CityUndergroundConfigData.level_m`) and a surface entrance (a hatch / stair kiosk) of this
## footprint (m: width, depth) and height (m) on the Site's lot, so the Site still reads on the map.
@export var underground_levels: Vector2i = Vector2i(2, 4)
@export var underground_entrance_m: Vector2 = Vector2(4.0, 3.0)
@export var underground_entrance_h_m: float = 3.0


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for u: StringName in CityZonesConfigData.LAND_USES:
		if u == &"water" or u == &"park":
			continue
		for tbl: Dictionary in [height_sigma, front_setback_m, age_band]:
			if not tbl.has(u):
				out.append("City buildings: a table has no row for %s." % u)
		if float(height_sigma.get(u, 0.0)) <= 0.0:
			out.append("City buildings: height_sigma %s must be above 0." % u)
	for c: StringName in USES:
		if float(storey_m.get(c, 0.0)) <= 0.0 or float(ground_m.get(c, 0.0)) <= 0.0:
			out.append("City buildings: use class %s needs a storey and a ground storey." % c)
	for t: StringName in TYPES:
		var b: Vector2i = basements.get(t, Vector2i(-1, -1))
		if b.x < 0 or b.y < b.x:
			out.append("City buildings: basements %s needs 0 <= least <= most." % t)
	if tower_lo <= 0.0 or tower_lo > 1.0 or budget_passes < 0 or slender_max < 1.0 or min_footprint_m <= 0.0 or crown_m < 0.0 \
			or habitable_depth_m <= 0.0 or tower_depth_m < habitable_depth_m or podium_m.x <= 0.0 or podium_m.y < podium_m.x \
			or tower_setback_m.x < 0.0 or tower_setback_m.y < tower_setback_m.x or second_p < 0.0 or second_p > 1.0 \
			or second_at <= 0.0 or second_at >= 1.0 or corp_storey_m <= 0.0 or corp_ground_m <= 0.0 or retail_ground_m <= 0.0:
		out.append("City buildings: budget, storey, footprint and massing numbers are out of range.")
	if corp_tower_range_m.x <= 0.0 or corp_tower_range_m.y < corp_tower_range_m.x or tower_boost < 1.0 or spike_share < 0.0 or spike_share > 1.0 \
			or landmark_share < 0.0 or landmark_share > 1.0 or spike_k < 1.0 or landmark_k < 1.0 or hq_rise_k < 1.0 or hq_rise_m <= 0.0 \
			or tower_h_max_m < corp_tower_range_m.y:
		out.append("City buildings: the tower height numbers are out of range.")
	for t: Variant in corp_ranges_m:
		var r: Vector2 = corp_ranges_m[t]
		if r.x <= 0.0 or r.y < r.x or r.y > tower_h_max_m:
			out.append("City buildings: corp_ranges_m %s is out of range." % String(t))
	for c: StringName in [&"office", &"retail", &"residential"]:
		if float(tower_cap_m.get(c, 0.0)) <= 0.0:
			out.append("City buildings: tower_cap_m needs %s." % c)
	for t: StringName in [&"corp_tower", &"office_tower", &"res_tower"]:
		if float(slender_by_type.get(t, 0.0)) < slender_max:
			out.append("City buildings: slender_by_type %s must be at least slender_max." % t)
	if corp_tower_h_m < office_tower_h_m or shed_h_m <= 0.0 or warehouse_h_m <= shed_h_m or rowhouse_storeys < 1 or walkup_storeys < rowhouse_storeys:
		out.append("City buildings: the type thresholds are out of order.")
	if underground_levels.x < 1 or underground_levels.y < underground_levels.x or underground_entrance_m.x <= 0.0 or underground_entrance_m.y <= 0.0 \
			or underground_entrance_h_m <= 0.0:
		out.append("City buildings: the underground building numbers are out of range.")
	return out
