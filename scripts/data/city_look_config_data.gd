class_name CityLookConfigData
extends Resource
## PG4q (A-208, art's city look): the numbers of the per-building look fields. Today only the wealth formula and the plate-parity census
## floors (everything else of art's `RECIPE.md` section 7 joins this file in art's slices 6 and 9). Read-only at runtime; the shipped
## values live in `content/config/city/city_look.tres`.
##
## wealth = clamp(w_land * land_rank[land_use] + w_hq * (1 - clamp(d_hq / d_hq_max_m, 0, 1)) + w_age * age + w_dens * p_tower, 0, 1);
## a corp or campus building is at least `corp_floor`; an informal building is at most `informal_cap` (see `CityBuildingFields.wealth`).

const CONFIG_PATH := "res://content/config/city/city_look.tres"

@export_group("Wealth")
@export var w_land: float = 0.55
@export var w_hq: float = 0.25
@export var w_age: float = 0.10
@export var w_dens: float = 0.10
## Distance (m) from the nearest corp HQ at which the HQ term reaches 0.
@export var d_hq_max_m: float = 1200.0
@export var corp_floor: float = 0.9
@export var informal_cap: float = 0.2
## The corp / campus flag (art RECIPE 1, PG4s): a building in a corp's territory whose nearest HQ is that corp's, within this many metres
## of it and of at least `corp_flag_min_storeys` storeys. The wealth corp floor applies through the flag.
@export var corp_flag_reach_m: float = 210.0
@export var corp_flag_min_storeys: int = 8
## The look-side land use (`CityBuildingFields.look_land_use`; PG2's `land_use` stays as it is): corp territory within this many metres
## of an HQ is `cbd`, the rest of a corp's territory is `commercial`.
@export var cbd_reach_m: float = 270.0
## Land use -> rank 0-1 (water and park share one value).
@export var land_rank: Dictionary = {
	&"cbd": 1.0, &"commercial": 0.75, &"civic": 0.6, &"mixed": 0.5, &"residential_mid": 0.4, &"transport": 0.35, &"residential_low": 0.3,
	&"port": 0.2, &"industrial": 0.15, &"informal": 0.05, &"park": 0.5, &"water": 0.5,
}

@export_group("Plate parity")
## The census (`CityPlateCensus`): per element, the stack-on count must be at least this share of the stack-off count. Elements not
## named here use `parity_floor` (a row is the element or "pose:element"). A value below 0.9 needs a stated reason in DECISIONS (PG4q) and goes to the designer.
@export var parity_floor: float = 0.9
@export var parity_floors: Dictionary = {}


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for u: StringName in CityZonesConfigData.LAND_USES:
		var r: float = float(land_rank.get(u, -1.0))
		if r < 0.0 or r > 1.0:
			out.append("City look: land_rank %s must be in 0..1." % u)
	if w_land < 0.0 or w_hq < 0.0 or w_age < 0.0 or w_dens < 0.0 or d_hq_max_m <= 0.0:
		out.append("City look: wealth weights must be >= 0 and d_hq_max_m above 0.")
	if corp_floor < 0.0 or corp_floor > 1.0 or informal_cap < 0.0 or informal_cap > 1.0:
		out.append("City look: corp_floor and informal_cap must be in 0..1.")
	if corp_flag_reach_m <= 0.0 or corp_flag_min_storeys < 1 or cbd_reach_m <= 0.0:
		out.append("City look: the corp flag and cbd reaches must be above 0.")
	if parity_floor < 0.0 or parity_floor > 1.0:
		out.append("City look: parity_floor must be in 0..1.")
	for k: Variant in parity_floors:
		if float(parity_floors[k]) < 0.0 or float(parity_floors[k]) > 1.0:
			out.append("City look: parity floor %s must be in 0..1." % String(k))
	return out


## The census floor of `element` at `pose`: the row "pose:element", else the row "element", else `parity_floor`.
func floor_of(element: StringName, pose: StringName = &"") -> float:
	var key := StringName("%s:%s" % [pose, element])
	if parity_floors.has(key):
		return float(parity_floors[key])
	return float(parity_floors.get(element, parity_floor))
