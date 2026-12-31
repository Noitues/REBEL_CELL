class_name CityBlocks
extends RefCounted
## PG3 (procgen S2, PROCGEN_REDESIGN 2.2): the blocks of a city seed. Each block is a closed simple polygon (world metres)
## bounded by street-graph edges; `id` is its index (row-major by centroid), with `district`, `land_use` (the zone map's byte),
## `faces` (its sides, each {"edge": edge id, "class": StringName, "side": 0 top / 1 right / 2 bottom / 3 left, "len_m"}),
## `area_m2` and the mean ground `slope` of its cells. Pure data.

var polys: Array[PackedVector2Array] = []
var centroid: PackedVector2Array = PackedVector2Array()
var district: Array[StringName] = []
var land_use: PackedByteArray = PackedByteArray()
var faces: Array = []
var area_m2: PackedFloat32Array = PackedFloat32Array()
var slope: PackedFloat32Array = PackedFloat32Array()
## The grid bearing (degrees) of the block's neighbourhood.
var bearing_deg: PackedFloat32Array = PackedFloat32Array()
## The raster cells (lots) the block's parent rect covers.
var cells: Array[Rect2i] = []


func count() -> int:
	return polys.size()


## The land use id of block `i`.
func use_of(i: int) -> StringName:
	return CityZoneMap.LAND_USES[land_use[i]]


## SHA-256 hex of the data (the determinism digest).
func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for i in polys.size():
		ctx.update(polys[i].to_byte_array())
		ctx.update(("%s:%d:%s" % [district[i], land_use[i], _face_key(i)]).to_utf8_buffer())
	ctx.update(area_m2.to_byte_array())
	ctx.update(slope.to_byte_array())
	return ctx.finish().hex_encode()


func _face_key(i: int) -> String:
	var parts := PackedStringArray()
	for f: Dictionary in faces[i]:
		parts.append("%d/%d" % [f["side"], f["edge"]])
	return ",".join(parts)
