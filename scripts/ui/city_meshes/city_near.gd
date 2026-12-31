class_name CityNear
extends RefCounted
## A part of the browser city as it is seen from close: the raid's houses in whole blocks (`quarter`), with their shadows, and for a raid its ground,
## streets, plan and roads. Read-only for all who borrow it.

## Metres round the blocks' own bounds in which houses are dressed.
const RIM := 40.0
## A block that is left out stands here, so that every other one keeps its number.
const AWAY := Vector2(1e6, 1e6)
const TILE := 320.0

## The houses, whole houses to a tile of `TILE` metres: what is not in the picture is not drawn.
var tiles: Array[ArrayMesh] = []
var shades: ArrayMesh
var ground: ArrayMesh
var streets: ArrayMesh
var plan: ArrayMesh
var roads: ArrayMesh
## The lights that stand on their heads in the wet of those roads.
var mirrors: ArrayMesh
## What RaidBoardMesher found on the way: where street lamps shine, and cars in yards.
var lamps: PackedVector2Array = []
var yard_cars: Array[Array] = []
## The blocks that have near houses, and the same as a row of texels (block number across, red 1: it has).
var quarter: PackedInt32Array = []
var _row: Image
var _texture: ImageTexture
## Ground that stays without houses (metres).
var _bare: Array[PackedVector2Array] = []


## The quarter of raid `model`. Runs on any thread.
static func of_raid(model: RaidBoardModel, look: RaidBoardLookData, far: CityFar) -> CityNear:
	var b: Array = model.data["box"]
	var box := Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]).grow(look.detail_far)
	var out := CityNear.new()
	var mesher := out._houses(model, look, far, far.blocks.blocks_in(box))
	out.ground = mesher.ground(model, CityFar.ALL)
	out.streets = mesher.streets(model, CityFar.ALL)
	out.plan = mesher.plan(model, box)
	out.roads = mesher.roads(model)
	out.mirrors = mesher.mirrors.mesh()
	out.lamps = mesher.lamps
	out.yard_cars = mesher.yard_cars
	return out


## Houses only, in the blocks whose middle is within `reach` metres of `at`, and in the block `at` lies in. Runs on any thread.
static func of_spot(at: Vector2, reach: float, look: RaidBoardLookData, far: CityFar) -> CityNear:
	var bare := RaidBoardModel.new()
	bare.city = far.city
	bare.data = {"blocks": CityFar.nobodys(far.city), "streets": [], "targets": [], "box": [at.x, at.y, at.x, at.y]}
	var here := far.blocks.block_at(at)
	var list := PackedInt32Array()
	for i in far.blocks.middles.size():
		if far.blocks.middles[i].distance_to(at) <= reach or (here >= 0 and far.blocks.groups[i] == far.blocks.groups[here]):
			list.append(i)
	var out := CityNear.new()
	out._bare.append(GenomeCore.ground())  # the mesher fills open ground with low houses
	out._houses(bare, look, far, list)
	return out


## The buildings `mesher` has just made, cut between houses into tiles `wide` units across; what stands in a yard is a tile of its own.
static func _tiles(mesher: RaidBoardMesher, wide: float) -> Array[ArrayMesh]:
	var parts: Dictionary[Vector2i, RaidBoardMesher] = {}
	var order: Array[Vector2i] = []
	var whose := mesher._whose
	var to := PackedInt32Array()  # where each point went, in its own tile
	to.resize(mesher._verts.size())
	var tile_of: Array[Vector2i] = []
	var from := 0
	var starts := PackedInt32Array()
	while from < mesher._verts.size():
		var end := from + 1
		while end < mesher._verts.size() and whose[end * 4] == whose[from * 4] and whose[end * 4 + 1] == whose[from * 4 + 1]:
			end += 1
		var yard := whose[from * 4 + 2] <= 0.0
		var key := Vector2i.MAX if yard else Vector2i(floori(whose[from * 4] / wide), floori(whose[from * 4 + 1] / wide))
		if not parts.has(key):
			parts[key] = RaidBoardMesher.new(mesher.look)
			order.append(key)
		var part := parts[key]
		var shift := part._verts.size() - from
		for i in range(from, end):
			to[i] = i + shift
		part._verts.append_array(mesher._verts.slice(from, end))
		part._normals.append_array(mesher._normals.slice(from, end))
		part._colors.append_array(mesher._colors.slice(from, end))
		part._uv.append_array(mesher._uv.slice(from, end))
		part._uv2.append_array(mesher._uv2.slice(from, end))
		part._light.append_array(mesher._light.slice(from, end))
		part._whose.append_array(whose.slice(from * 4, end * 4))
		starts.append(from)
		tile_of.append(key)
		from = end
	for i in range(0, mesher._index.size(), 3):
		var part := parts[tile_of[starts.bsearch(mesher._index[i], false) - 1]]
		for k in 3:
			part._index.append(to[mesher._index[i + k]])
	var out: Array[ArrayMesh] = []
	for key in order:
		out.append(parts[key]._mesh())
	return out


## All its houses as one mesh, for who has to look at each of them.
func whole() -> ArrayMesh:
	var out := ArrayMesh.new()
	for t in tiles:
		for i in t.get_surface_count():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t.surface_get_arrays(i), [], {}, t.surface_get_format(i))
	return out


## The houses as nodes under one called `named`, drawn with `material`.
func stand(named: String, material: Material) -> Node3D:
	var out := Node3D.new()
	out.name = named
	hang(out, material)
	return out


## The same under `place`.
func hang(place: Node3D, material: Material) -> void:
	for mesh in tiles:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material
		place.add_child(node)


## Builds the houses of the blocks `list`, as high as `far` draws them, and returns the mesher that did it.
func _houses(model: RaidBoardModel, look: RaidBoardLookData, far: CityFar, list: PackedInt32Array) -> RaidBoardMesher:
	var map := far.blocks
	quarter = list
	var mesher := RaidBoardMesher.new(look)
	if list.is_empty():
		shades = ArrayMesh.new()
		_mark(far.city.blocks.size())
		return mesher
	var box := PencilShapes.bounds(far.city.blocks[list[0]])
	for i in list:
		box = box.merge(PencilShapes.bounds(far.city.blocks[i]))
	box = box.grow(RIM)
	var part := RaidBoardModel.new()
	part.corners = model.corners
	part.city = _only(far.city, look, map, list)
	part.data = model.data.duplicate()
	part.lots.append_array(_bare)
	var small := box.grow(-look.detail_far)  # the mesher adds that again; a small box turns inside out and comes back
	part.data["box"] = [small.position.x, small.position.y, small.end.x, small.end.y]
	var made := mesher.buildings(part, box)
	tiles = _tiles(mesher, TILE * look.metre)
	shades = made[1]
	var filled := {}  # a block no house was left in keeps its masses
	for i in range(0, mesher._whose.size(), 4):
		if mesher._whose[i + 3] > 0.0:
			filled[Vector2(mesher._whose[i], mesher._whose[i + 1])] = true
	var groups := {}
	for p: Vector2 in filled:
		var b := map.block_at(p / look.metre)
		if b >= 0:
			groups[map.groups[b]] = true
	quarter = PackedInt32Array()
	for i in list:
		if groups.has(map.groups[i]):
			quarter.append(i)
	_mark(far.city.blocks.size())
	return mesher


func _mark(blocks: int) -> void:
	var row := PackedByteArray()
	row.resize(blocks)
	for i in quarter:
		row[i] = 255
	_row = Image.create_from_data(blocks, 1, false, Image.FORMAT_R8, row)


## A copy of `city` with houses only in the blocks `list`, every number as it was; great blocks are cut into pieces that leave the streets free.
func _only(city: RaidBoardCity, look: RaidBoardLookData, map: CityBlockMap, list: PackedInt32Array) -> RaidBoardCity:
	var out := RaidBoardCity.new()
	out.corners = city.corners
	out.courses = city.courses
	out.kinds = city.kinds
	out.ends = city.ends
	out.river = city.river
	out.decks = city.decks
	out.heights = city.heights.duplicate()
	var great := CityGreatBlock.all(city)
	var under: Array[Rect2] = []
	for g in great:
		under.append(PencilShapes.bounds(city.footprints[g]).grow(1.0))
	var free := PackedInt32Array()  # numbers of houses that are not built, for the pieces
	for i in city.footprints.size():
		var foot := city.footprints[i]
		var keep := foot.size() > 2
		if keep:
			var bounds := PencilShapes.bounds(foot)
			keep = quarter.has(map.block_at(bounds.get_center()))
			for u in under:
				keep = keep and not u.encloses(bounds)
		out.footprints.append(foot if keep else PackedVector2Array())
		if not keep:
			free.append(i)
	var away := PackedVector2Array([AWAY, AWAY + Vector2(1, 0), AWAY + Vector2(0, 1)])
	for i in city.blocks.size():
		out.blocks.append(city.blocks[i] if quarter.has(i) else away)
	var next := 0
	for i in list:
		for g in great:
			for piece in CityGreatBlock.pieces(city.footprints[g], city.blocks[i]):
				if next < free.size():
					out.footprints[free[next]] = piece[0]
					out.heights[free[next]] = float(piece[1]) / look.height_share
					next += 1
	return out


## `quarter` for the shaders.
func texture() -> ImageTexture:
	if _texture == null:
		_texture = ImageTexture.create_from_image(_row)
	return _texture
