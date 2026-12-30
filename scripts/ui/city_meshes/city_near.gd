class_name CityNear
extends RefCounted
## A part of the browser city as it is seen from close: the raid's houses in whole blocks (`quarter`), with their shadows, and for a raid its ground,
## streets, plan and roads. Read-only for all who borrow it.

## Metres round the blocks' own bounds in which houses are dressed.
const RIM := 40.0
## A block that is left out stands here, so that every other one keeps its number.
const AWAY := Vector2(1e6, 1e6)

var houses: ArrayMesh
var shades: ArrayMesh
var ground: ArrayMesh
var streets: ArrayMesh
var plan: ArrayMesh
var roads: ArrayMesh
## What RaidBoardMesher found on the way: where street lamps shine, and cars in yards.
var lamps: PackedVector2Array = []
var yard_cars: Array[Array] = []
## The blocks that have near houses, and the same as a row of texels (block number across, red 1: it has).
var quarter: PackedInt32Array = []
var _row: Image
var _texture: ImageTexture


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
	out._houses(bare, look, far, list)
	return out


## Builds the houses of the blocks `list`, as high as `far` draws them, and returns the mesher that did it.
func _houses(model: RaidBoardModel, look: RaidBoardLookData, far: CityFar, list: PackedInt32Array) -> RaidBoardMesher:
	var map := far.blocks
	quarter = list
	var mesher := RaidBoardMesher.new(look)
	if list.is_empty():
		houses = ArrayMesh.new()
		shades = ArrayMesh.new()
		_mark(model.city.blocks.size())
		return mesher
	var box := PencilShapes.bounds(model.city.blocks[list[0]])
	for i in list:
		box = box.merge(PencilShapes.bounds(model.city.blocks[i]))
	box = box.grow(RIM)
	var part := RaidBoardModel.new()
	part.corners = model.corners
	part.city = _only(far.city, look, map, list)
	part.data = model.data.duplicate()
	var small := box.grow(-look.detail_far)  # the mesher adds that again; a small box turns inside out and comes back
	part.data["box"] = [small.position.x, small.position.y, small.end.x, small.end.y]
	var made := mesher.buildings(part, box)
	houses = made[0]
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
	_mark(model.city.blocks.size())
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
