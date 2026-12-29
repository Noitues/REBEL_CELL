class_name RaidBoardMesher
extends RefCounted
## The raid board's city as a few merged meshes: ground, buildings with their roof lines, streets, blueprint.
## Pure geometry from the city and the look; the materials carry the light.

## A ribbon's kind, as `raid_street.gdshaderinc` reads it.
enum Ribbon { CITY, PLAN, PLAN_TUNNEL, PLAN_BRIDGE, PLAN_DECK, PLAN_SHUT, BORDER, DECK }

## Heights of the flat layers in metres, so none fights another.
## The bare ground under the blocks, and how far past the screen it reaches.
const BASE_Y := -1.0
const BASE_GROW := 2000.0
const WATER_Y := 0.5
const STREET_Y := 1.0
const PLAN_Y := 2.0
const BORDER_Y := 2.5
const MITRE_MAX := 2.0
const WATER_ZONE := 3.0
const SHADOW_Y := 1.5
## What a building's face is, as `raid_building.gdshader` reads it (UV2.y).
const WALL := 0.5
const ROOF := 1.0
const INK := 2.0
const RIM := 3.0

var look: RaidBoardLookData
var _verts: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colors: PackedColorArray = []
var _uv: PackedVector2Array = []
var _uv2: PackedVector2Array = []
var _light: PackedColorArray = []
var _index: PackedInt32Array = []


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look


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
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	return mesh


## A flat polygon of city points `up` metres high.
func _flat(poly: PackedVector2Array, up: float, color: Color, uv2: Vector2) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	var base := _verts.size()
	for p in poly:
		_vertex(world(p, up), Vector3.UP, color, p, uv2)
	for t in tris:
		_index.append(base + t)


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
	return _mesh()


## The buildings inside `area`: [their mesh, the shadows they cast].
func buildings(model: RaidBoardModel, area: Rect2) -> Array[ArrayMesh]:
	_clear()
	var shades := RaidBoardMesher.new(look)
	var near: Array = model.data["box"]
	var detail := Rect2(near[0], near[1], near[2] - near[0], near[3] - near[1]).grow(look.detail_far)
	var zone_at := _zone_finder(model, area)
	for i in model.city.footprints.size():
		var poly := model.city.footprints[i]
		if poly.size() < 3 or not area.has_point(poly[0]):
			continue
		if Geometry2D.is_polygon_clockwise(poly):
			poly = poly.duplicate()
			poly.reverse()
		var z: int = zone_at.call((poly[0] + poly[poly.size() / 2]) * 0.5)
		var up := minf(look.height_max, model.city.heights[i] * look.height_share)
		var id := float(i % 997)
		_flat(poly, up, look.building[z], Vector2(id, ROOF))
		_edge(poly, up, look.building[z], id)
		if detail.has_point(poly[0]):
			_roof_boxes(poly, up, look.building[z], id, i)
			shades._shade(poly, up)
		var along := 0.0
		for k in poly.size():
			var a := poly[k]
			var b := poly[(k + 1) % poly.size()]
			var d := a.distance_to(b)
			if d < 0.01:
				continue
			var n := Vector3(b.y - a.y, 0, a.x - b.x) / d
			var base := _verts.size()
			_vertex(world(a), n, look.building[z], Vector2(along, 0), Vector2(id, 0.0))
			_vertex(world(b), n, look.building[z], Vector2(along + d, 0), Vector2(id, WALL))
			_vertex(world(b, up), n, look.building[z], Vector2(along + d, up), Vector2(id, WALL))
			_vertex(world(a, up), n, look.building[z], Vector2(along, up), Vector2(id, 0.0))
			_index.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
			along += d
		while _light.size() < _verts.size():
			_light.append(look.window_light[z])
	return [_mesh(), shades._mesh()]


## The roof's drawn edge: an ink line round it and the lit parapet inside.
func _edge(poly: PackedVector2Array, up: float, color: Color, id: float) -> void:
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var inward := (b - a).normalized().orthogonal() * -1.0
		for q: Array in [[0.0, look.ink_m, INK], [look.ink_m, look.ink_m + look.rim_m, RIM]]:
			var base := _verts.size()
			for p: Vector2 in [a + inward * q[0], b + inward * q[0], b + inward * q[1], a + inward * q[1]]:
				_vertex(world(p, up + 0.3), Vector3.UP, color, p, Vector2(id, q[2]))
			_index.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))


## Plant on the bigger roofs: one or two boxes, where they fit.
func _roof_boxes(poly: PackedVector2Array, up: float, color: Color, id: float, i: int) -> void:
	var box := PencilShapes.bounds(poly)
	if minf(box.size.x, box.size.y) < look.roof_box.x * 3.0:
		return
	for n in 1 + i % 2:
		var at := box.position + box.size * Vector2(0.3 + 0.4 * absf(sin(i * 1.7 + n * 2.1)), 0.3 + 0.4 * absf(sin(i * 2.9 + n)))
		var half := look.roof_box * Vector2(0.5 + 0.3 * absf(sin(i * 0.7)), 0.5) * 1.0
		var ring := PackedVector2Array([at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)])
		if Geometry2D.intersect_polygons(ring, poly).size() != 1 or not Geometry2D.is_point_in_polygon(ring[0], poly) or not Geometry2D.is_point_in_polygon(ring[2], poly):
			continue
		var top := up + look.roof_box.y * 0.8
		var first := _verts.size()
		for p in ring:
			_vertex(world(p, top), Vector3.UP, color.lightened(0.12), p, Vector2(id, ROOF))
		_index.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))
		first = _verts.size()  # its side to the camera, in ink
		for q: Array in [[ring[3], up], [ring[2], up], [ring[2], top], [ring[3], top]]:
			_vertex(world(q[0], q[1]), Vector3.BACK, color, q[0], Vector2(id, INK))
		_index.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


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


## Every street of the city inside `area`, with its traffic, and the highway decks above them.
func streets(model: RaidBoardModel, area: Rect2) -> ArrayMesh:
	_clear()
	for i in model.city.courses.size():
		var line := model.city.courses[i]
		var kind := model.city.kinds[i]
		if kind == RaidBoardCity.Kind.TUNNEL or not area.grow(200.0).has_point(line[0]):
			continue
		_ribbon(line, look.avenue_half if kind == RaidBoardCity.Kind.AVENUE else look.street_half, STREET_Y, look.roof_line[0], Ribbon.CITY, i)
	for i in model.city.decks.size():
		_ribbon(model.city.decks[i], look.deck_half, look.deck_height, look.roof_line[0], Ribbon.DECK, i)
	return _mesh()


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
		var half := look.plan_half * (0.7 if s["kind"] == "alley" else 1.0)
		_ribbon(model.course(i), half, PLAN_Y, Color(look.plan_line, 0.85 if int(s["zone"]) == RaidBoardModel.Zone.YOURS else 0.4), kind, i)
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


func _ribbon(line: PackedVector2Array, half: float, up: float, color: Color, kind: Ribbon, id: int) -> void:
	var along := 0.0
	var tag := Vector2(kind, float(id % 97) / 97.0)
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
