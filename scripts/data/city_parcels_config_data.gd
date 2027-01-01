class_name CityParcelsConfigData
extends Resource
## PG4 (procgen S4, PROCGEN_REDESIGN 2.4, designer answers A-189): the numbers of the parcel stage (CityParcels): lot depth and
## frontage by land use, the assembly chance, the HQ campus superblocks, the industrial yard parcels and the grain cap.
## Everything is metres. Read-only at runtime; the shipped values live in `content/config/city/city_parcels.tres`.

const CONFIG_PATH := "res://content/config/city/city_parcels.tres"

@export_group("Depth and frontage")
## Land use -> Vector2 (least, most) lot depth in metres; a block face draws one depth inside it (never over a third of the block's short side).
@export var depth_m: Dictionary = {
	&"cbd": Vector2(30.0, 45.0), &"commercial": Vector2(25.0, 40.0), &"mixed": Vector2(25.0, 40.0), &"residential_mid": Vector2(25.0, 35.0),
	&"residential_low": Vector2(30.0, 40.0), &"informal": Vector2(8.0, 15.0), &"industrial": Vector2(60.0, 120.0), &"port": Vector2(60.0, 120.0),
	&"civic": Vector2(30.0, 45.0), &"transport": Vector2(30.0, 45.0),
}
## Land use -> Vector4 (median, least, most, sigma): the log-normal frontage draw of one parcel.
@export var frontage_m: Dictionary = {
	&"cbd": Vector4(40.0, 30.0, 60.0, 0.3), &"commercial": Vector4(18.0, 12.0, 30.0, 0.3), &"mixed": Vector4(15.0, 10.0, 25.0, 0.3),
	&"residential_mid": Vector4(20.0, 15.0, 30.0, 0.25), &"residential_low": Vector4(15.0, 12.0, 20.0, 0.2), &"informal": Vector4(6.0, 4.0, 8.0, 0.25),
	&"industrial": Vector4(90.0, 60.0, 150.0, 0.3), &"port": Vector4(90.0, 60.0, 150.0, 0.3), &"civic": Vector4(40.0, 25.0, 60.0, 0.3),
	&"transport": Vector4(40.0, 25.0, 60.0, 0.3),
}
## A strip is never deeper than this share of the block's short side (the rest is the court).
@export var depth_max_share: float = 0.45
## The lane left between a ring of parcels and the next ring inside it (m): skewed block sides are not square to each other.
@export var ring_gap_m: float = 0.6
## Land uses whose court is filled with further rings of parcels (the lane grain of informal housing).
@export var fill_court: PackedStringArray = PackedStringArray(["informal"])
## The last parcel of a face absorbs the remainder when it is under this share of the median frontage.
@export var absorb_share: float = 0.6

@export_group("Assembly")
## Land use -> the chance that a block assembles two or three consecutive parcels into one tower site.
@export var assembly_k: Dictionary = {
	&"cbd": 0.5, &"commercial": 0.25, &"mixed": 0.15, &"residential_mid": 0.05, &"residential_low": 0.05, &"informal": 0.0,
	&"industrial": 0.0, &"port": 0.0, &"civic": 0.05, &"transport": 0.0,
}
## An assembly starts at a parcel of at least this frontage (a tower floorplate), merges this many neighbours (least, most).
@export var tower_frontage_min_m: float = 30.0
@export var assembly_merge: Vector2i = Vector2i(2, 3)

@export_group("Campus, industry, grain")
## HQ precinct blocks (campus superblocks): 1..N parcels per block, the block inset by this many metres on each side (plaza ring).
@export var campus_parcels: Vector2i = Vector2i(1, 3)
@export var campus_inset_m: float = 14.0
## Industrial / port blocks: parcels per block (least, most), and the yard inset on every side.
@export var industrial_parcels: Vector2i = Vector2i(1, 3)
@export var yard_m: float = 10.0
## The most parcels one block may hold: a block over it widens its frontage median until it fits (the instance budget).
@export var max_parcels_per_block: int = 60
## Blocks under this area (m2) take no parcels (a sliver).
@export var min_block_area_m2: float = 1500.0
## Parcels with a side under this length (m) are dropped.
@export var min_side_m: float = 3.0
## A Site keeps its lot's footprint: its parcel is the lot cell inset by this many metres.
@export var site_inset_m: float = 6.0
## The netrun street run's frontage (coordinator option a): a street's side lot with no building record seats on the parcel building whose
## footprint lies within this many metres of the lot's center (nearest first).
@export var frontage_reach_m: float = 90.0


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for u: StringName in CityZonesConfigData.LAND_USES:
		if u == &"water" or u == &"park":
			continue
		for tbl: Dictionary in [depth_m, frontage_m, assembly_k]:
			if not tbl.has(u):
				out.append("City parcels: a table has no row for %s." % u)
		var d: Vector2 = depth_m.get(u, Vector2.ZERO)
		var f: Vector4 = frontage_m.get(u, Vector4.ZERO)
		if d.x <= 0.0 or d.y < d.x:
			out.append("City parcels: depth_m %s needs 0 < least <= most." % u)
		if f.y <= 0.0 or f.x < f.y or f.z < f.x or f.w < 0.0:
			out.append("City parcels: frontage_m %s needs 0 < least <= median <= most, sigma >= 0." % u)
		if float(assembly_k.get(u, 0.0)) < 0.0 or float(assembly_k.get(u, 0.0)) > 1.0:
			out.append("City parcels: assembly_k %s is a chance in [0, 1]." % u)
	if depth_max_share <= 0.0 or depth_max_share > 0.5:
		out.append("City parcels: depth_max_share is in (0, 0.5].")
	if absorb_share <= 0.0 or absorb_share >= 1.0 or tower_frontage_min_m <= 0.0 or assembly_merge.x < 2 or assembly_merge.y < assembly_merge.x:
		out.append("City parcels: absorb share, tower frontage and the assembly merge are out of range.")
	if campus_parcels.x < 1 or campus_parcels.y < campus_parcels.x or industrial_parcels.x < 1 or industrial_parcels.y < industrial_parcels.x \
			or max_parcels_per_block < 4 or min_block_area_m2 <= 0.0 or min_side_m <= 0.0 or yard_m < 0.0 or campus_inset_m < 0.0 or site_inset_m < 0.0 or frontage_reach_m <= 0.0:
		out.append("City parcels: campus, industry and grain numbers are out of range.")
	return out
