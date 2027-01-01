class_name RaidBoardMesher
extends RefCounted
## The raid board's city as a few merged meshes: ground, buildings with their roof lines, streets, blueprint.
## Pure geometry from the city and the look; the materials carry the light.

## A ribbon's kind, as `raid_street.gdshaderinc` reads it.
enum Ribbon { CITY, PLAN, PLAN_TUNNEL, PLAN_BRIDGE, PLAN_DECK, PLAN_SHUT, BORDER, DECK, PLAN_BARRED }

## Heights of the flat layers in metres, so none fights another.
## The bare ground under the blocks, and how far past the screen it reaches.
const BASE_Y := -1.0
const BASE_GROW := 2000.0
const WATER_Y := 0.5
const STREET_Y := 1.0
const PLAN_Y := 2.0
const LIT_OVER := 0.15  # a lit street over the plan
const BORDER_Y := 2.5
const MITRE_MAX := 2.0
const WATER_ZONE := 3.0
const QUAY_ZONE := 4.0
const SHADOW_Y := 1.5
## What a building's face is, as `raid_building.gdshader` reads it (UV2.y).
const WALL := 0.5
const ROOF := 1.0
const INK := 2.0
const RIM := 3.0
const PLANT := 4.0
const PLANT_SIDE := 5.0
const METAL := 6.0
const TANK := 7.0
const GLASS := 8.0
const BOARD := 9.0
const AWNING := 10.0
const SHOP := 26.0  # metres of front, as raid_building.gdshader draws them
const FLOOR := 11.0
## Kinds of roof: fans, a water tank, a hut with an aerial, skylights, a billboard.
const ROOFS := 5
## A road's parts, as `raid_road.gdshader` reads them, and their heights.
const WALK := 0.0
const ROAD := 1.0
const CORNER := 2.0
const POST := 3.0
const LAMP := 4.0
const LAMP_OUT := 6.4  # from a lamp's foot to the middle of what shines
const WALK_Y := 1.15
const ROAD_Y := 1.3
const CORNER_Y := 1.42
const LAYERS := 11
const LAYER := 0.01
## The tallest a building can be cut down by, as its colour's alpha 1 (`raid_building.gdshader`), and the grid streets are looked up in (metres).
const CUT_MOST := 200.0
const CELL := 160.0
const SMALLEST := 60.0
## Twice the area (square metres) under which a triangle is a line.
const THIN := 0.5
## The grid taken ground is looked up in (metres): no smaller than a filled lot.
const LOT := 40.0
const SIGHT_STEP := 9.0
## Of what the camera's slope allows, how much a house before a street uses: its pavement and roadway stay in sight.
const SIGHT_LESS := 0.75

var look: RaidBoardLookData
var _verts: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colors: PackedColorArray = []
var _uv: PackedVector2Array = []
var _uv2: PackedVector2Array = []
var _light: PackedColorArray = []
var _index: PackedInt32Array = []
var _whose: PackedFloat32Array = []  # for buildings: where each point's house stands (world x, z), how wide and how high it is
## Where the light of every street lamp falls (city metres).
var lamps: PackedVector2Array = []
## Places in yards where a car stands: [city point, the way it faces] each.
var yard_cars: Array[Array] = []
## What of all this stands on its head in the wet streets.
var mirrors: RaidBoardMirrors
var _yard: Array[Array] = []  # what else stands there: [its foot, its number]
var _lots: Array[PackedVector2Array] = []  # the houses of the raid's sites: they stay in sight too
var _house: PackedFloat32Array = []  # the house at hand: its middle, how wide and how high it is (world)
var _cut := 0.0  # and what is cut off it, of CUT_MOST
var _near: Dictionary = {}  # cell -> the raid's streets through it: [line, the ground it takes]


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	mirrors = RaidBoardMirrors.new(look)


## World point of city point `p` at `up` metres.
func world(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(p.x, up, p.y) * look.metre


func _clear() -> void:
	_verts = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_uv = PackedVector2Array()
	_uv2 = PackedVector2Array()
	_light = PackedColorArray()
	_index = PackedInt32Array()
	_whose = PackedFloat32Array()


func _vertex(at: Vector3, normal: Vector3, color: Color, uv: Vector2, uv2: Vector2) -> void:
	_verts.append(at)
	_normals.append(normal)
	_colors.append(color)
	_uv.append(uv)
	_uv2.append(uv2)


func _mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if _index.is_empty():
		return mesh
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _verts
	a[Mesh.ARRAY_NORMAL] = _normals
	a[Mesh.ARRAY_COLOR] = _colors
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_INDEX] = _index
	var flags := 0
	if _light.size() == _verts.size():
		var bytes := PackedByteArray()
		bytes.resize(_light.size() * 4)
		for i in _light.size():
			bytes.encode_u32(i * 4, _light[i].to_abgr32())
		a[Mesh.ARRAY_CUSTOM0] = bytes
		flags = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if _whose.size() == _verts.size() * 4:
		a[Mesh.ARRAY_CUSTOM1] = _whose
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	CityShelf.remember(mesh, a, flags)
	return mesh


## A flat polygon of city points `up` metres high.
func _flat(poly: PackedVector2Array, up: float, color: Color, uv2: Vector2) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	var base := _verts.size()
	for p in poly:
		_vertex(world(p, up), Vector3.UP, color, p, uv2)
	for t in range(0, tris.size(), 3):
		var from := poly[tris[t]]
		if absf((poly[tris[t + 1]] - from).cross(poly[tris[t + 2]] - from)) < THIN:
			continue  # no width, so nothing across it can be worked out: its pixels come out invalid and bloom white
		for k in 3:
			_index.append(base + tris[t + k])


## The blocks of the city inside `area`, each in the tone of whose ground it is, and the river.
func ground(model: RaidBoardModel, area: Rect2) -> ArrayMesh:
	_clear()
	var a := area.grow(BASE_GROW)
	_flat(PackedVector2Array([a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]), BASE_Y, look.ground[0], Vector2.ZERO)
	for i in model.city.blocks.size():
		var poly := model.city.blocks[i]
		if area.intersects(PencilShapes.bounds(poly)):
			var z := model.block_zone(i)
			_flat(poly, 0.0, look.ground[z], Vector2(z, 0))
	_flat(model.city.river, WATER_Y, look.water, Vector2(WATER_ZONE, 0))
	var quay := _inset(model.city.river, look.quay)
	for k in quay.size():  # the wall the water stands against
		var n := (k + 1) % quay.size()
		if area.has_point(quay[k]):
			_quad([world(model.city.river[k], WATER_Y + 0.3), world(model.city.river[n], WATER_Y + 0.3), world(quay[n], WATER_Y + 0.3), world(quay[k], WATER_Y + 0.3)], Vector3.UP, look.pavement,
				[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector2(QUAY_ZONE, 0))
	return _mesh()


## The buildings inside `area`: [their mesh, the shadows they cast].
func buildings(model: RaidBoardModel, area: Rect2) -> Array[ArrayMesh]:
	_clear()
	var shades := RaidBoardMesher.new(look)
	var near: Array = model.data["box"]
	var detail := Rect2(near[0], near[1], near[2] - near[0], near[3] - near[1]).grow(look.detail_far)
	var zone_at := _zone_finder(model, area)
	_find_streets(model)
	mirrors.open(_courses(model))
	var stand: Array[Array] = []  # [its foot, its height, its number]
	var houses := {}  # cell -> the feet in it, near the raid
	_lots = model.lots
	for lot in model.lots:
		_take(houses, lot)
	for i in model.city.footprints.size():
		var foot := model.city.footprints[i]
		if foot.size() < 3 or not area.has_point(foot[0]):
			continue
		foot = _clear_of_streets(foot)
		if foot.is_empty():
			continue
		if Geometry2D.is_polygon_clockwise(foot):
			foot = foot.duplicate()
			foot.reverse()
		if detail.has_point(foot[0]):
			if _in_deck(foot, model) or _area_of(foot) * 2.0 / PencilShapes.length_of(foot) < look.thin_least:  # and no house is a mere front
				continue
			foot = _clear_of_houses(foot, houses)
			if foot.is_empty():
				continue
			_take(houses, foot)
		stand.append([foot, model.city.heights[i], i])
	stand.append_array(_fill(model, detail, stand))
	for q in stand:
		var poly: PackedVector2Array = q[0]
		var i := int(q[2])
		var z: int = zone_at.call((poly[0] + poly[poly.size() / 2]) * 0.5)
		var up := minf(look.height_max, float(q[1]) * look.height_share)
		var id := float(i % 997)
		var first := _verts.size()
		var cut := maxf(0.0, up - _low_roof(poly)) / CUT_MOST
		var box := PencilShapes.bounds(poly)
		var mid := box.get_center() * look.metre
		_house = PackedFloat32Array([mid.x, mid.y, box.size.length() * 0.5 * look.metre, up * look.metre])
		_cut = cut
		_flat(_inset(poly, look.parapet.x), up - look.parapet.y, look.building[z], Vector2(id, ROOF))
		_edge(poly, up, look.building[z], id)
		if detail.has_point(poly[0]):
			_roof_boxes(poly, up - look.parapet.y, look.building[z], id, i)
			_dress(poly, cut * CUT_MOST, up, look.building[z], id, i)
			shades._shade(poly, up)
			mirrors.shops(poly, id, cut, _house)
		_walls(poly, 0.0, up, look.building[z], id)
		while _light.size() < _verts.size():
			_light.append(Color(look.window_light[z], up / CUT_MOST))
		if detail.has_point(poly[0]) and RaidBoardEffects.luck(i + 401) < look.tier_share and up - cut * CUT_MOST > look.tier_least:
			_tier(poly, up, z, id, i)
		if minf(box.size.x, box.size.y) > look.step_least:
			_steps(poly, up, z, id, minf(box.size.x, box.size.y) * look.step_back)
		for v in range(first, _verts.size()):
			_colors[v].a = cut
			_whose.append_array(_house)
	for q in _yard:
		_furnish(q[0], int(q[1]))
	_whose.resize(_verts.size() * 4)  # what stands in a yard stays
	for line in model.city.decks:
		for k in line.size() - 1:
			if area.has_point(line[k]) and line[k].distance_to(line[k + 1]) > 0.1:
				var side := (line[k + 1] - line[k]).orthogonal().normalized() * look.deck_half
				shades._shade(PackedVector2Array([line[k] + side, line[k + 1] + side, line[k + 1] - side, line[k] - side]), look.deck_height)
	return [_mesh(), shades._mesh()]


## What sticks out of the walls of building `poly` that the close look sees: awnings over its shops, a fire escape, a sign. `cut` metres of its
## height are gone down there.
func _dress(poly: PackedVector2Array, cut: float, up: float, color: Color, id: float, i: int) -> void:
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var here := Vector2(-cos(yaw), sin(yaw))
	var along := 0.0
	for k in poly.size():
		var a := poly[k]
		var d := poly[(k + 1) % poly.size()] - a
		var long := d.length()
		if long < 0.1:
			continue
		d /= long
		var out := d.orthogonal()
		if out.dot(here) > 0.25 and long > 12.0:
			var n := ceilf(along / SHOP)
			var bay := maxf(0.0, n * SHOP - along)
			while bay + 10.0 < long:
				var wide := minf(SHOP * 0.62, long - bay - 1.5)
				if RaidBoardEffects.luck(i * 5 + int(n) * 3 + k) < 0.6 and up - cut > 13.0:
					var p := a + d * (bay + 1.2)
					var q := p + d * wide
					var w := look.awning
					_quad([world(p + out * w.x, cut + w.z), world(q + out * w.x, cut + w.z), world(q, cut + w.y), world(p, cut + w.y)], Vector3(out.x * 0.5, 0.8, out.y * 0.5).normalized(), color,
						[Vector2(0, 1), Vector2(wide, 1), Vector2(wide, 0), Vector2(0, 0)], Vector2(id + n, AWNING))
					_quad([world(p + out * w.x, cut + w.z - 1.3), world(q + out * w.x, cut + w.z - 1.3), world(q + out * w.x, cut + w.z), world(p + out * w.x, cut + w.z)], Vector3(out.x, 0, out.y), color,
						[Vector2(0, 1.6), Vector2(wide, 1.6), Vector2(wide, 1), Vector2(0, 1)], Vector2(id + n, AWNING))
				n += 1.0
				bay += SHOP
			var floors := floori((up - cut - 16.0) / FLOOR)
			var at := a + d * long * (0.3 + 0.4 * RaidBoardEffects.luck(i + k * 7))
			if floors > 0 and long > 20.0 and RaidBoardEffects.luck(i + k * 13 + 5) < 0.45:
				for f in floors:
					var high := cut + 14.0 + f * FLOOR
					_box(_along_wall(at + out * 1.7, d, out, Vector2(5.0, 1.6)), high, high + 0.5, color, id, METAL, METAL)
					for rail in 2:
						_box(_along_wall(at + out * 3.2, d, out, Vector2(5.0, 0.14)), high + 1.8 + rail * 1.5, high + 2.1 + rail * 1.5, color, id, METAL, METAL)
					for post: float in [-4.8, 0.0, 4.8]:
						_box(_along_wall(at + d * post + out * 3.2, d, out, Vector2(0.16, 0.16)), high, high + 3.6, color, id, METAL, METAL)
					if f > 0:  # the stairs from the floor below
						var from := at + out * 2.0 + d * (4.0 if f % 2 == 0 else -4.0)
						var to := at + out * 2.0 - d * (4.0 if f % 2 == 0 else -4.0)
						_quad([world(from - out * 0.5, high - FLOOR + 0.5), world(from + out * 0.5, high - FLOOR + 0.5), world(to + out * 0.5, high), world(to - out * 0.5, high)], Vector3.UP, color,
							[Vector2(-0.95, 0), Vector2(0.95, 0), Vector2(0.95, 1), Vector2(-0.95, 1)], Vector2(id, METAL))
			elif floors > 0 and RaidBoardEffects.luck(i + k * 3 + 9) < look.blade_signs:  # a sign that stands out from the wall
				_box(_along_wall(at + out * 2.6, d, out, Vector2(0.4, 2.2)), cut + 13.0, cut + minf(24.0, up - cut - 1.0), color, id + k, METAL, BOARD)
				mirrors.sign(at + out * 2.6, out, 2.2, Vector2(13.0, minf(24.0, up - cut - 1.0)), id + k, _cut, _house)
		along += long
	while _light.size() < _verts.size():
		_light.append(Color(look.window_light[0], up / CUT_MOST))


## A rectangle round `at`, `half.x` along the wall and `half.y` out from it, as `_box` wants it.
static func _along_wall(at: Vector2, d: Vector2, out: Vector2, half: Vector2) -> PackedVector2Array:
	var ring := PackedVector2Array([at - d * half.x + out * half.y, at + d * half.x + out * half.y, at + d * half.x - out * half.y, at - d * half.x - out * half.y])
	if Geometry2D.is_polygon_clockwise(ring) != Geometry2D.is_polygon_clockwise(_square(Vector2.ZERO, Vector2.ONE)):
		ring.reverse()
	return ring


## What stands in a yard on `foot`: bins, drinks machines, a stall, a stack of crates, or a car.
func _furnish(foot: PackedVector2Array, n: int) -> void:
	var mid := (foot[0] + foot[2]) * 0.5
	var d := (foot[3] - foot[0]).normalized()
	var out := d.orthogonal()
	var first := _verts.size()
	var id := float(n % 997)
	var kind := RaidBoardEffects.luck(n + 51)
	if kind < 0.42:
		yard_cars.append([mid, d if n % 2 == 0 else -d])
		return
	if kind < 0.7:  # machines that sell drinks: they never go out while there is power
		for k in 3:
			var side := (k - 1) * 4.3
			if k == 2 and n % 3 == 0:
				continue
			_box(_along_wall(mid + d * side, d, out, Vector2(1.9, 1.6)), 0.6, 8.4, look.bins[(n + k) % look.bins.size()].darkened(0.2), id + k, METAL, METAL)
			for front: float in [-1.8, 1.8]:
				_box(_along_wall(mid + d * side + out * front, d, out, Vector2(1.7, 0.2)), 1.6, 8.0, look.bins[(n + k) % look.bins.size()], id + k, METAL, BOARD)
	elif kind < 0.78:
		for k in 2:
			_box(_along_wall(mid + d * (k * 7.4 - 3.7), d, out, Vector2(3.1, 2.0)), 0.6, 4.6, look.bins[(n + k) % look.bins.size()], id + k, METAL, METAL)
	elif kind < 0.92:  # a stall under a cloth, its lamp on
		var cloth: Color = look.bins[n % look.bins.size()].lightened(0.25)
		_box(_along_wall(mid, d, out, Vector2(5.2, 1.6)), 0.6, 3.6, look.rust.darkened(0.3), id, METAL, METAL)
		for side: float in [-5.0, 5.0]:
			_box(_along_wall(mid + d * side + out * 2.4, d, out, Vector2(0.25, 0.25)), 0.6, 8.0, look.rust.darkened(0.5), id, METAL, METAL)
		_box(_along_wall(mid, d, out, Vector2(6.0, 3.4)), 8.0, 8.7, cloth, id, METAL, METAL)
		_box(_along_wall(mid + out * 3.3, d, out, Vector2(4.6, 0.3)), 6.0, 7.8, cloth, id, METAL, BOARD)
	else:
		for q: Vector3 in [Vector3(-2.4, 0, 0), Vector3(2.4, 0.3, 0), Vector3(0.2, 0, 4.2)]:
			_box(_along_wall(mid + d * q.x + out * q.y, d.rotated(q.y), out.rotated(q.y), Vector2(2.1, 2.1)), q.z, q.z + 4.0, look.rust.lerp(look.pavement, 0.3).darkened(0.45), id, METAL, METAL)
	for v in range(first, _verts.size()):
		_colors[v].a = 0.0
	while _light.size() < _verts.size():
		_light.append(Color(look.window_light[0], 0.0))


## The steps of a corporation's great block on top of `poly`, each `back` metres in from the one below.
func _steps(poly: PackedVector2Array, up: float, z: int, id: float, back: float) -> void:
	for n in look.step_count:
		var inner := Geometry2D.offset_polygon(poly, -back * (n + 1.0))
		if inner.is_empty():
			return
		var foot := inner[0]
		if Geometry2D.is_polygon_clockwise(foot):
			foot.reverse()
		var from := up + n * look.step_high
		_flat(_inset(foot, look.parapet.x), from + look.step_high - look.parapet.y, look.building[z], Vector2(id, ROOF))
		_edge(foot, from + look.step_high, look.building[z], id)
		_walls(foot, from, from + look.step_high, look.building[z], id)
		while _light.size() < _verts.size():
			_light.append(Color(look.window_light[z], minf(1.0, (from + look.step_high) / CUT_MOST)))


## A smaller storey on top of building `poly`, set back from its walls.
func _tier(poly: PackedVector2Array, up: float, z: int, id: float, i: int) -> void:
	var inner := Geometry2D.offset_polygon(poly, -look.tier_back)
	if inner.is_empty() or _area_of(inner[0]) < look.tier_back * look.tier_back * 6.0:
		return
	var foot := inner[0]
	if Geometry2D.is_polygon_clockwise(foot):
		foot.reverse()
	var high := up + lerpf(look.tier_high.x, look.tier_high.y, RaidBoardEffects.luck(i + 77))
	_flat(_inset(foot, look.parapet.x), high - look.parapet.y, look.building[z], Vector2(id, ROOF))
	_edge(foot, high, look.building[z], id)
	_walls(foot, up - look.parapet.y, high, look.building[z], id)
	while _light.size() < _verts.size():
		_light.append(Color(look.window_light[z], high / CUT_MOST))


## The walls round `poly` from `low` to `up` metres.
func _walls(poly: PackedVector2Array, low: float, up: float, color: Color, id: float) -> void:
	var along := 0.0
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var d := a.distance_to(b)
		if d < 0.01:
			continue
		var n := Vector3(b.y - a.y, 0, a.x - b.x) / d
		var base := _verts.size()
		_vertex(world(a, low), n, color, Vector2(along, low), Vector2(id, 0.0))
		_vertex(world(b, low), n, color, Vector2(along + d, low), Vector2(id, WALL))
		_vertex(world(b, up), n, color, Vector2(along + d, up), Vector2(id, WALL))
		_vertex(world(a, up), n, color, Vector2(along, up), Vector2(id, 0.0))
		_index.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
		along += d


## The ground a stretch of highway from `a` to `b` keeps free of houses.
func _under_deck(a: Vector2, b: Vector2) -> PackedVector2Array:
	var side := (b - a).orthogonal().normalized() * (look.deck_half + look.deck_clear)
	return PackedVector2Array([a + side, b + side, b - side, a - side])


## Whether house `foot` would stand in the highway.
func _in_deck(foot: PackedVector2Array, model: RaidBoardModel) -> bool:
	var room := PencilShapes.bounds(foot).grow(look.deck_half + look.deck_clear)
	for line in model.city.decks:
		for k in line.size() - 1:
			var on := Rect2(line[k], Vector2.ZERO).expand(line[k + 1])
			if room.intersects(on, true) and line[k].distance_to(line[k + 1]) > 0.1 and not Geometry2D.intersect_polygons(foot, _under_deck(line[k], line[k + 1])).is_empty():
				return true
	return false


## Small houses for the lots the city's plan leaves bare round the raid, in rows along their block: [foot, height, number] each. A few
## lots stay open. Only for the eye: no rule knows of them.
func _fill(model: RaidBoardModel, detail: Rect2, stand: Array[Array]) -> Array[Array]:
	var taken := {}  # cell -> the feet in it
	for q in stand:
		if detail.has_point((q[0] as PackedVector2Array)[0]):
			_take(taken, q[0])
	for lot in model.lots:
		_take(taken, lot)
	for line in model.city.decks:  # nothing stands under the highway
		for k in line.size() - 1:
			if detail.has_point(line[k]) and line[k].distance_to(line[k + 1]) > 0.1:
				_take(taken, _under_deck(line[k], line[k + 1]))
	var out: Array[Array] = []
	var n := model.city.footprints.size()
	for b in model.city.blocks.size():
		var block := model.city.blocks[b]
		if not detail.intersects(PencilShapes.bounds(block)):
			continue
		var along := Vector2.RIGHT
		var long := 0.0
		for k in block.size():
			var d := block[(k + 1) % block.size()] - block[k]
			if d.length() > long:
				long = d.length()
				along = d / long
		var turned := Transform2D(along.angle(), Vector2.ZERO)
		var box := PencilShapes.bounds(turned.affine_inverse() * block)
		for part in 2:  # houses first, then what stands in the yards they leave
			var step := look.fill_step if part == 0 else look.yard_step
			for x in floori(box.size.x / step.x):
				for y in floori(box.size.y / step.y):
					n += 1
					var spot := turned * (box.position + (Vector2(x, y) + Vector2.ONE * 0.5) * step)
					if RaidBoardEffects.luck(n) < (look.fill_open if part == 0 else look.yard_open) or (part == 1 and not _near.has(Vector2i((spot / CELL).floor()))):  # what yards hold is never seen from close
						continue
					var size := step * (0.82 + 0.16 * RaidBoardEffects.luck(n + 17))
					var foot := turned * PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
					var at := turned * (box.position + Vector2(x, y) * step)
					for k in 4:
						foot[k] += at
					if not detail.has_point(foot[0]) or not _is_free(foot, block, taken) or not Geometry2D.intersect_polygons(foot, model.city.river).is_empty():
						continue
					_take(taken, foot)
					if part == 0:
						out.append([foot, lerpf(look.fill_high.x, look.fill_high.y, RaidBoardEffects.luck(n + 31)), n])
					else:
						_yard.append([foot, n])
	return out


func _take(taken: Dictionary, foot: PackedVector2Array) -> void:
	var box := PencilShapes.bounds(foot)
	for x in range(floori(box.position.x / LOT), floori(box.end.x / LOT) + 1):
		for y in range(floori(box.position.y / LOT), floori(box.end.y / LOT) + 1):
			var key := Vector2i(x, y)
			if not taken.has(key):
				taken[key] = []
			(taken[key] as Array).append(foot)


## Is `foot` inside `block`, on ground nobody has `taken`, and clear of the raid's streets? The cheap questions come first.
func _is_free(foot: PackedVector2Array, block: PackedVector2Array, taken: Dictionary) -> bool:
	var beside := {}
	for p: Vector2 in [(foot[0] + foot[2]) * 0.5, foot[0], foot[1], foot[2], foot[3]]:
		for other: PackedVector2Array in taken.get(Vector2i(floori(p.x / LOT), floori(p.y / LOT)), []):
			if Geometry2D.is_point_in_polygon(p, other):
				return false
			beside[other] = true
	for p in foot:
		if not Geometry2D.is_point_in_polygon(p, block):
			return false
	for other: PackedVector2Array in beside:
		if not Geometry2D.intersect_polygons(foot, other).is_empty():
			return false
	return _area_of(_clear_of_streets(foot)) >= _area_of(foot) * 0.99


## The roof's drawn edge: an ink line round it and the lit parapet inside.
func _edge(poly: PackedVector2Array, up: float, color: Color, id: float) -> void:
	var inner := _inset(poly, look.parapet.x)
	var along := 0.0
	for k in poly.size():
		var n := (k + 1) % poly.size()
		var d := poly[k].distance_to(poly[n])
		var out := (poly[n] - poly[k]).orthogonal().normalized()
		_quad([world(poly[k], up), world(poly[n], up), world(inner[n], up), world(inner[k], up)], Vector3.UP, color,
			[Vector2(along, 0), Vector2(along + d, 0), Vector2(along + d, 1), Vector2(along, 1)], Vector2(id, RIM))
		_quad([world(inner[k], up - look.parapet.y), world(inner[n], up - look.parapet.y), world(inner[n], up), world(inner[k], up)], Vector3(-out.x, 0, -out.y), color,
			[Vector2(along, 0), Vector2(along + d, 0), Vector2(along + d, 1), Vector2(along, 1)], Vector2(id, INK))
		along += d


func _quad(at: Array[Vector3], normal: Vector3, color: Color, uv: Array[Vector2], uv2: Vector2) -> void:
	var first := _verts.size()
	for k in 4:
		_vertex(at[k], normal, color, uv[k], uv2)
	_index.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


## `poly` with every side `by` metres further in, corner for corner; where it is too narrow for that, less.
static func _inset(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	var turn := -1.0 if Geometry2D.is_polygon_clockwise(poly) else 1.0
	var out := PackedVector2Array()
	for k in poly.size():
		var a := (poly[k] - poly[(k - 1 + poly.size()) % poly.size()]).normalized().orthogonal() * -turn
		var b := (poly[(k + 1) % poly.size()] - poly[k]).normalized().orthogonal() * -turn
		var mid := a + b
		var far := by * 2.0 / maxf(mid.length_squared(), 0.5)
		var short := minf(poly[k].distance_to(poly[(k - 1 + poly.size()) % poly.size()]), poly[k].distance_to(poly[(k + 1) % poly.size()]))
		out.append(poly[k] + (mid * far).limit_length(short * 0.45))
	return out


## Plant on the bigger roofs: boxes with a fan on top, where they fit.
func _roof_boxes(poly: PackedVector2Array, up: float, color: Color, id: float, i: int) -> void:
	var box := PencilShapes.bounds(poly)
	if minf(box.size.x, box.size.y) < look.roof_box.x * 2.4:
		return
	var spots: Array[Vector2] = []
	for n in 3:
		var at := box.position + box.size * Vector2(0.25 + 0.5 * absf(sin(i * 1.7 + n * 2.1)), 0.25 + 0.5 * absf(sin(i * 2.9 + n)))
		if Array(_square(at, Vector2.ONE * look.roof_box.x * 0.65)).all(func(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, poly)) \
				and spots.all(func(p: Vector2) -> bool: return p.distance_to(at) > look.roof_box.x * 1.3):
			spots.append(at)
	var kind := int(RaidBoardEffects.luck(i * 3 + 1) * ROOFS)
	for n in spots.size():
		var at := spots[n]
		var half := look.roof_box.x * (0.4 + 0.25 * absf(sin(i * 0.7 + n)))
		var tall := look.roof_box.y
		if n == 0 and kind == 1:  # a water tank on legs
			var t := look.roof_tank
			for leg: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_box(_square(at + leg * t.x * 0.6, Vector2.ONE * 0.5), up, up + t.z, color, id, METAL, METAL)
			_prism(at, t.x, t.x, up + t.z, up + t.z + t.y, color, id, TANK)
			_prism(at, t.x * 1.12, 0.05, up + t.z + t.y, up + t.z + t.y + t.x * 0.7, color, id, METAL)
		elif n == 0 and kind == 2:  # the hut of the stairs, an aerial beside it
			_box(_square(at, Vector2(half * 1.2, half * 0.8)), up, up + tall * 1.4, color, id, METAL, PLANT_SIDE)
			_box(_square(at + Vector2(half * 1.6, 0), Vector2.ONE * 0.35), up, up + tall * 3.4, color, id, METAL, METAL)
			for bar in 3:
				_box(_square(at + Vector2(half * 1.6, 0), Vector2(2.6 - bar * 0.6, 0.25)), up + tall * (2.3 + bar * 0.4), up + tall * (2.36 + bar * 0.4), color, id, METAL, METAL)
		elif n == 0 and kind == 3:  # skylights in a row
			for q in 3:
				var on := at + Vector2((q - 1) * half * 1.2, 0)
				_box(_square(on, Vector2(half * 0.42, half * 0.9)), up, up + 1.6, color, id, GLASS, METAL)
		elif n == 0 and kind == 4:  # a billboard on posts, its face to the lower side of the picture
			var wide := look.roof_box.x * 1.1
			for side: float in [-0.7, 0.7]:
				_box(_square(at + Vector2(side * wide, 0), Vector2.ONE * 0.4), up, up + tall, color, id, METAL, METAL)
			_box(_square(at, Vector2(wide, 0.7)), up + tall * 0.6, up + tall * 2.2, color, id, METAL, BOARD)
			mirrors.sign(at, Vector2.RIGHT, wide, Vector2(up + tall * 0.6, up + tall * 2.2) - Vector2.ONE * _cut * CUT_MOST, id, _cut, _house)
		elif n > 0 and kind > 0:  # a duct, not another fan
			if n == 1:
				_box(_square(at, Vector2(half * 1.3, 1.3) if i % 2 == 0 else Vector2(1.3, half * 1.3)), up + 0.6, up + 3.2, color, id, METAL, METAL)
				_box(_square(at + (Vector2(half * 1.3, 0) if i % 2 == 0 else Vector2(0, half * 1.3)), Vector2.ONE * 1.8), up, up + 4.4, color, id, METAL, METAL)
		else:
			_box(_square(at, Vector2.ONE * half), up, up + tall, color, id, PLANT, PLANT_SIDE)


## A rectangle round `at`, `half` its size, as `_box` wants it.
static func _square(at: Vector2, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)])


## Something round on a roof: eight sides from radius `from` at height `low` to radius `to` at `high`.
func _prism(at: Vector2, from: float, to: float, low: float, high: float, color: Color, id: float, side: float) -> void:
	for k in 8:
		var a := Vector2.RIGHT.rotated(TAU * k / 8.0)
		var b := Vector2.RIGHT.rotated(TAU * (k + 1) / 8.0)
		var n := (a + b).normalized()
		var first := _verts.size()
		for q: Array in [[at + a * from, low, Vector2(-1, 0)], [at + b * from, low, Vector2(1, 0)], [at + b * to, high, Vector2(1, 1)], [at + a * to, high, Vector2(-1, 1)]]:
			_vertex(world(q[0], q[1]), Vector3(n.x, 0, n.y), color, q[2], Vector2(id, side))
		_index.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


## A box on the ground `ring` (counter-clockwise seen from above) from `low` to `high` metres; its faces tell the shader what they are.
func _box(ring: PackedVector2Array, low: float, high: float, color: Color, id: float, top: float, side: float) -> void:
	var first := _verts.size()
	var uv: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in 4:
		_vertex(world(ring[k], high), Vector3.UP, color, uv[k], Vector2(id, top))
	_index.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))
	for k in 4:
		var a := ring[k]
		var b := ring[(k + 1) % 4]
		var n := (b - a).orthogonal().normalized()
		first = _verts.size()
		_vertex(world(a, low), Vector3(n.x, 0, n.y), color, Vector2(-1, 0), Vector2(id, side))
		_vertex(world(b, low), Vector3(n.x, 0, n.y), color, Vector2(1, 0), Vector2(id, side))
		_vertex(world(b, high), Vector3(n.x, 0, n.y), color, Vector2(1, 1), Vector2(id, side))
		_vertex(world(a, high), Vector3(n.x, 0, n.y), color, Vector2(-1, 1), Vector2(id, side))
		_index.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


# --- the raid's streets as places ----------------------------------------------------------

func _find_streets(model: RaidBoardModel) -> void:
	_near.clear()
	for i in (model.data["streets"] as Array).size():
		if model.data["streets"][i]["kind"] == "tunnel":
			continue
		var line := model.course(i)
		var takes := Geometry2D.offset_polyline(line, look.road_half, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT)
		if takes.is_empty():
			continue
		var box := PencilShapes.bounds(line, look.road_half)
		for x in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
			for y in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
				var key := Vector2i(x, y)
				if not _near.has(key):
					_near[key] = []
				(_near[key] as Array).append([line, takes[0]])


## What is left of building `poly` beside the raid's streets: its biggest piece, or nothing when that is a sliver.
func _clear_of_streets(poly: PackedVector2Array) -> PackedVector2Array:
	var box := PencilShapes.bounds(poly)
	var seen := {}
	for x in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
		for y in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
			for q: Array in _near.get(Vector2i(x, y), []):
				if seen.has(q[0]):
					continue
				seen[q[0]] = true
				var most := 0.0
				var kept := PackedVector2Array()
				for piece in Geometry2D.clip_polygons(poly, q[1]):
					var big := _area_of(piece)
					if not Geometry2D.is_polygon_clockwise(piece) and big > most:
						most = big
						kept = piece
				if most < SMALLEST:
					return PackedVector2Array()
				poly = kept
	return poly


## What is left of `foot` beside the houses that stand already (some of the plan's overlap, and their walls would lie in one another).
func _clear_of_houses(foot: PackedVector2Array, houses: Dictionary) -> PackedVector2Array:
	var box := PencilShapes.bounds(foot)
	var seen := {}
	for x in range(floori(box.position.x / LOT), floori(box.end.x / LOT) + 1):
		for y in range(floori(box.position.y / LOT), floori(box.end.y / LOT) + 1):
			for other: PackedVector2Array in houses.get(Vector2i(x, y), []):
				if seen.has(other):
					continue
				seen[other] = true
				var both := 0.0
				for piece in Geometry2D.intersect_polygons(foot, other):
					both += _area_of(piece)
				if both < 1.0:
					continue
				var most := 0.0
				var kept := PackedVector2Array()
				for piece in Geometry2D.clip_polygons(foot, other):
					if not Geometry2D.is_polygon_clockwise(piece) and _area_of(piece) > most:
						most = _area_of(piece)
						kept = piece
				if most < SMALLEST:
					return PackedVector2Array()
				foot = kept
	return foot


static func _area_of(poly: PackedVector2Array) -> float:
	var sum := 0.0
	for k in poly.size():
		sum += poly[k].cross(poly[(k + 1) % poly.size()])
	return absf(sum) * 0.5


## How high building `poly` may be in the close look: a street of the raid and the house of its site behind it stay in sight.
func _low_roof(poly: PackedVector2Array) -> float:
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var away := Vector2(cos(yaw), -sin(yaw))
	var rise := tan(deg_to_rad(look.low_pitch))
	var most := look.low_roof.y
	var rim := PackedVector2Array()
	for k in poly.size():  # a long wall hides a street between its corners too
		var b := poly[(k + 1) % poly.size()]
		var parts := maxi(1, ceili(poly[k].distance_to(b) / (SIGHT_STEP * 2.0)))
		for i in parts:
			rim.append(poly[k].lerp(b, float(i) / parts))
	for p in rim:
		var far := SIGHT_STEP
		while look.low_roof.x + far * rise * SIGHT_LESS < most:
			var on := p + away * far
			for q: Array in _near.get(Vector2i(floori(on.x / CELL), floori(on.y / CELL)), []):
				if Geometry2D.is_point_in_polygon(on, q[1]):
					most = minf(most, look.low_roof.x + (far - SIGHT_STEP) * rise * SIGHT_LESS)
					break
			for lot in _lots:
				if Geometry2D.is_point_in_polygon(on, lot):
					most = minf(most, look.low_roof.x + (far - SIGHT_STEP) * rise * SIGHT_LESS)
			far += SIGHT_STEP
	return most


## The courses of all streets a raid is fought in.
func _courses(model: RaidBoardModel) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for i in (model.data["streets"] as Array).size():
		if model.data["streets"][i]["kind"] != "tunnel":
			out.append(model.course(i))
	return out


## The raid's streets as they are down there: pavements, roadway, crossings and lamps.
func roads(model: RaidBoardModel) -> ArrayMesh:
	_clear()
	var meet := {}
	for s: Dictionary in model.data["streets"]:
		for n: int in [int(s["a"]), int(s["b"])]:
			meet[n] = int(meet.get(n, 0)) + 1
	for i in (model.data["streets"] as Array).size():
		var s: Dictionary = model.data["streets"][i]
		if s["kind"] == "tunnel":
			continue
		var line := model.course(i)
		var flags := Palette.VINYL_INK  # not a colour here: what raid_road.gdshader reads of a street
		flags.r = float(int(meet[int(s["a"])]) > 2)
		flags.g = float(int(meet[int(s["b"])]) > 2)
		flags.b = float(i % 97) / 97.0
		flags.a = _lamps(line) / 255.0
		var over := float(i % LAYERS) * LAYER  # where streets run into each other one lies on top, whole
		_strip(line, look.road_half, WALK_Y + over * 0.5, WALK, flags)
		_strip(line, look.road_lane, ROAD_Y + over, ROAD, flags)
	for n: int in meet:
		var ring := PackedVector2Array()
		for k in 20:
			ring.append(model.corners[n] + Vector2.RIGHT.rotated(TAU * k / 20.0) * look.road_lane * 1.02)
		_flat(ring, CORNER_Y if int(meet[n]) > 2 else (WALK_Y + ROAD_Y) * 0.5, Palette.VINYL_INK, Vector2(CORNER, 0))
	var courses: Array[PackedVector2Array] = []
	for i in (model.data["streets"] as Array).size():
		courses.append(model.course(i))
	for line in model.city.decks:
		_flyover(line, courses)
	return _mesh()


## What holds the highway up: its two walls and a pier every so often, never in a street of the raid.
func _flyover(line: PackedVector2Array, courses: Array[PackedVector2Array]) -> void:
	var gone := 0.0
	for k in line.size() - 1:
		var long := line[k].distance_to(line[k + 1])
		if long < 0.1:
			continue
		var d := (line[k + 1] - line[k]) / long
		for way: float in [-1.0, 1.0]:
			var out := d.orthogonal() * way * look.deck_half
			var base := _verts.size()
			for v: Array in [[line[k], -look.deck_deep, 0.0], [line[k + 1], -look.deck_deep, long], [line[k + 1], look.deck_wall, long], [line[k], look.deck_wall, 0.0]]:
				_vertex(world(v[0] + out, look.deck_height + float(v[1])), Vector3(out.x, 0, out.y).normalized(), Palette.VINYL_INK, Vector2(gone + float(v[2]), float(v[1])), Vector2(WALK, 0))
			_index.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
		var next := ceilf(gone / look.deck_step) * look.deck_step
		while next < gone + long:
			var at := line[k] + d * (next - gone)
			var clear := true
			for course in courses:
				for c in course.size() - 1:
					clear = clear and Geometry2D.get_closest_point_to_segment(at, course[c], course[c + 1]).distance_to(at) > look.road_half
			if clear:
				var a := d * 2.0
				var b := d.orthogonal() * look.deck_half * 0.7
				var from := _verts.size()
				_box(PackedVector2Array([at - a - b, at + a - b, at + a + b, at - a + b]), 0.0, look.deck_height - look.deck_deep, Palette.VINYL_INK, 0.0, 0.0, 0.0)
				for v in range(from, _verts.size()):
					_uv2[v] = Vector2(WALK, 0)
			next += look.deck_step
		gone += long


func _strip(line: PackedVector2Array, half: float, up: float, kind: float, flags: Color) -> void:
	var from := _verts.size()
	_ribbon(line, half, up, flags, Ribbon.CITY, 0)
	var long := PencilShapes.length_of(line)
	for v in range(from, _verts.size()):
		_uv[v].y *= half
		_uv2[v] = Vector2(kind, long)


## The lamps along street `line`; which of its first eight could be put up, a bit each.
func _lamps(line: PackedVector2Array) -> int:
	var stand := 0
	var long := PencilShapes.length_of(line)
	var n := 0
	while (n + 0.5) * look.lamp_step < long:
		var part := PencilShapes.trim(line, (n + 0.5) * look.lamp_step - 0.5, (n + 0.5) * look.lamp_step + 0.5)
		if part.size() > 1:
			var d := (part[part.size() - 1] - part[0]).normalized()
			var out := d.orthogonal() * (-1.0 if n % 2 == 0 else 1.0)
			var foot := part[0] + out * (look.road_lane + 3.0)
			var at := part[0] + out * (look.road_half - 3.0)
			if Array(lamps).any(func(p: Vector2) -> bool: return p.distance_to(at) < look.lamp_step * 0.6):
				n += 1
				continue  # one is enough for a corner
			lamps.append(at)
			mirrors.lamp(foot - out * LAMP_OUT)
			if n < 8:
				stand |= 1 << n
			_post(foot, d, out, Vector2(-0.45, 0.45), 0.0, look.lamp_high, POST)
			_post(foot, d, out, Vector2(-7.0, 0.45), look.lamp_high - 0.7, look.lamp_high, POST)
			_post(foot, d * 3.0, out, Vector2(-8.8, -4.4), look.lamp_high - 1.3, look.lamp_high - 0.7, LAMP)  # its light shows round the hood
			_post(foot, d * 2.0, out, Vector2(-8.2, -4.0), look.lamp_high - 0.7, look.lamp_high + 0.3, POST)
		n += 1
	return stand


func _post(foot: Vector2, d: Vector2, out: Vector2, reach: Vector2, low: float, high: float, kind: float) -> void:
	var ring := PackedVector2Array([foot + out * reach.x - d * 0.45, foot + out * reach.y - d * 0.45, foot + out * reach.y + d * 0.45, foot + out * reach.x + d * 0.45])
	var from := _verts.size()
	_box(ring, low, high, Palette.VINYL_INK, 0.0, 0.0, 0.0)
	for v in range(from, _verts.size()):
		_uv2[v] = Vector2(kind, 0)
		_uv[v] = foot  # all of a lamp goes when it would hide a unit


## The shadow a building `up` metres high casts on the ground: its foot swept along the light.
func _shade(poly: PackedVector2Array, up: float) -> void:
	var far := look.shadow * up
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var base := _verts.size()
		for p: Vector2 in [a, b, b + far, a + far]:
			_vertex(world(p, SHADOW_Y), Vector3.UP, look.sky, p, Vector2.ZERO)
		_index.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var cast := PackedVector2Array()
	for p in poly:
		cast.append(p + far)
	_flat(cast, SHADOW_Y, look.sky, Vector2.ZERO)


## A Callable(point) -> the zone of the block it stands in (corp ground outside every block).
func _zone_finder(model: RaidBoardModel, area: Rect2) -> Callable:
	var near: Array[Array] = []
	for i in model.city.blocks.size():
		var box := PencilShapes.bounds(model.city.blocks[i])
		if model.block_zone(i) != RaidBoardModel.Zone.CORP and area.intersects(box):
			near.append([box, i])
	return func(p: Vector2) -> int:
		for q: Array in near:
			if (q[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, model.city.blocks[int(q[1])]):
				return model.block_zone(int(q[1]))
		return RaidBoardModel.Zone.CORP


## Every street of the city inside `area`, with its traffic, and the highway decks above them. What it is besides its kind: 1 an avenue, 2 on your ground,
## 4 one of the main roads that lead the eye (CityGuides).
func streets(model: RaidBoardModel, area: Rect2) -> ArrayMesh:
	_clear()
	var zone_at := _zone_finder(model, area)
	var guides := CityGuides.of(model.city)
	for i in model.city.courses.size():
		var line := model.city.courses[i]
		var kind := model.city.kinds[i]
		if kind == RaidBoardCity.Kind.TUNNEL or not area.grow(200.0).has_point(line[0]):
			continue
		_ribbon(line, look.avenue_half if kind == RaidBoardCity.Kind.AVENUE else look.street_half, STREET_Y, look.roof_line[0], Ribbon.CITY, i,
			int(kind == RaidBoardCity.Kind.AVENUE) + 2 * int(_ours_beside(line, zone_at)) + 4 * int(guides.streets.has(i)))
	for i in model.city.decks.size():
		_ribbon(model.city.decks[i], look.deck_half, look.deck_height, look.roof_line[0], Ribbon.DECK, i)
	return _mesh()


## Whether your ground lies on a side of the street `line`.
func _ours_beside(line: PackedVector2Array, zone_at: Callable) -> bool:
	var k := (line.size() - 1) / 2
	var off := (line[k + 1] - line[k]).normalized().orthogonal() * look.road_half * 2.0
	var mid := (line[k] + line[k + 1]) * 0.5
	return zone_at.call(mid + off) == RaidBoardModel.Zone.YOURS or zone_at.call(mid - off) == RaidBoardModel.Zone.YOURS


## The blueprint: the streets this raid can use, by kind, and the outline of your ground and of the DMZ.
func plan(model: RaidBoardModel, area: Rect2) -> ArrayMesh:
	_clear()
	_borders(model, area)
	for i in (model.data["streets"] as Array).size():
		var s: Dictionary = model.data["streets"][i]
		var kind := Ribbon.PLAN
		match String(s["kind"]):
			"tunnel":
				kind = Ribbon.PLAN_TUNNEL
			"bridge":
				kind = Ribbon.PLAN_BRIDGE
			"overpass":
				kind = Ribbon.PLAN_DECK
			"works", "dead":
				kind = Ribbon.PLAN_SHUT
		var half := look.plan_half * look.plan_bed * (0.7 if s["kind"] == "alley" else 1.0)
		_ribbon(model.course(i), half, PLAN_Y, Color(look.plan_line, 0.7 if int(s["zone"]) == RaidBoardModel.Zone.YOURS else 0.28), kind, i, i + 1)
	return _mesh()


## The streets `lines` of the plan once more, just over it (RaidBoardLitWays).
func lit(lines: Array[PackedVector2Array]) -> ArrayMesh:
	_clear()
	for i in lines.size():
		_ribbon(lines[i], look.plan_half * look.plan_bed, PLAN_Y + LIT_OVER, look.plan_line, Ribbon.PLAN, i)
	return _mesh()


## The streets `lines` of the plan as nobody gets through them, over it.
func shut(lines: Array[PackedVector2Array]) -> ArrayMesh:
	_clear()
	for i in lines.size():
		_ribbon(lines[i], look.plan_half * look.plan_bed, PLAN_Y + LIT_OVER, look.plan_line, Ribbon.PLAN_BARRED, i)
	return _mesh()


## Where a block of one zone meets a lower one, a line just inside the higher ground.
func _borders(model: RaidBoardModel, area: Rect2) -> void:
	var sides := {}  # undirected segment -> [zone, zone]
	for i in model.city.blocks.size():
		var poly := model.city.blocks[i]
		for k in poly.size():
			var a := Vector2i(poly[k])
			var b := Vector2i(poly[(k + 1) % poly.size()])
			var key := [a, b] if a < b else [b, a]
			if not sides.has(key):
				sides[key] = []
			(sides[key] as Array).append(model.block_zone(i))
	for i in model.city.blocks.size():
		var z := model.block_zone(i)
		var poly := model.city.blocks[i]
		if z == RaidBoardModel.Zone.CORP or not area.intersects(PencilShapes.bounds(poly)):
			continue
		var inward := 1.0 if Geometry2D.is_polygon_clockwise(poly) else -1.0
		for k in poly.size():
			var a := poly[k]
			var b := poly[(k + 1) % poly.size()]
			if a.distance_to(b) < 1.0:
				continue
			var key := [Vector2i(a), Vector2i(b)] if Vector2i(a) < Vector2i(b) else [Vector2i(b), Vector2i(a)]
			var other: Array = sides[key]
			var low: int = other.min() if other.size() > 1 else 0
			if low >= z:
				continue
			var shift := (b - a).normalized().orthogonal() * inward * -(look.plan_half + look.border_half)
			_ribbon(PackedVector2Array([a + shift, b + shift]), look.border_half, BORDER_Y, look.border if z == RaidBoardModel.Zone.YOURS else Color(look.border_dmz, 0.5), Ribbon.BORDER, k)


func _ribbon(line: PackedVector2Array, half: float, up: float, color: Color, kind: Ribbon, id: int, more: int = 0) -> void:
	var along := 0.0
	var tag := Vector2(kind, float(id % 97) / 97.0 + more)
	for k in line.size():
		var before := (line[k] - line[k - 1]).normalized() if k > 0 else (line[1] - line[0]).normalized()
		var after := (line[k + 1] - line[k]).normalized() if k < line.size() - 1 else before
		var side := (before + after).normalized().orthogonal()
		var wide := half * minf(MITRE_MAX, 1.0 / maxf(0.2, absf(side.dot(before.orthogonal()))))
		if k > 0:
			along += line[k].distance_to(line[k - 1])
		_vertex(world(line[k] - side * wide, up), Vector3.UP, color, Vector2(along, -1), tag)
		_vertex(world(line[k] + side * wide, up), Vector3.UP, color, Vector2(along, 1), tag)
		if k > 0:
			var b := _verts.size() - 4
			_index.append_array(PackedInt32Array([b, b + 1, b + 2, b + 2, b + 1, b + 3]))
