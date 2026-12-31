class_name RaidBoardMirrors
extends RefCounted
## What stands on its head in the wet streets of a raid: every lit shop, sign, roof board and lamp that really is beside one, and nothing else. The mesher
## tells it of each as it builds it; `mesh` lays them on the ground and `raid_mirror.gdshader` turns them towards the camera. A shop's or a sign's colour is not
## known here: its house's number and its own go along, and both shaders make the same colour of them.

const POOL := 0.0  # a shop's light on the ground before it
const SHOP := 1.0
const SIGN := 2.0
const LAMP := 3.0
const BAY := 26.0  # metres of front, as raid_building.gdshader draws them
const GLASS := Vector2(0.08, 0.92)  # from where to where of a bay
const TUBE := 11.8  # how high over the street a shop's light ends
const SHORT := 3.0  # so little of a shop is no shop
const UP := 1.46  # over the roadway and its crossings, under all that is painted on them

var look: RaidBoardLookData
var _verts: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colors: PackedColorArray = []
var _uv: PackedVector2Array = []
var _uv2: PackedVector2Array = []
var _what: PackedFloat32Array = []
var _whose: PackedFloat32Array = []
var _road: PackedFloat32Array = []
var _index: PackedInt32Array = []
var _lines: Array[PackedVector2Array] = []


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look


## The streets the light can lie on.
func open(lines: Array[PackedVector2Array]) -> void:
	_lines = lines


func count() -> int:
	return _verts.size() / 4


## The shops along the foot of house `poly`, number `id`; `whose` = its middle, how wide and how high it is (world), `cut` = the share of CUT_MOST that is gone of it.
func shops(poly: PackedVector2Array, id: float, cut: float, whose: PackedFloat32Array) -> void:
	var along := 0.0
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var long := a.distance_to(b)
		if long < 0.01:
			continue
		var d := (b - a) / long
		var out := Vector2(d.y, -d.x)
		for n in range(floori(along / BAY), floori((along + long) / BAY) + 1):
			var from := maxf(along, (n + GLASS.x) * BAY)
			var to := minf(along + long, (n + GLASS.y) * BAY)
			if to - from < SHORT:
				continue
			var mid := a + d * ((from + to) * 0.5 - along)
			var road := _road_at(mid, look.road_half + look.mirror_shop)
			if road.is_empty():
				continue
			var half := (to - from) * 0.5
			_add(POOL, mid, out, half, Vector2(0.0, TUBE), Vector2(id, n), cut, whose, road)
			_add(SHOP, mid, out, half, Vector2(0.0, TUBE), Vector2(id, n), cut, whose, road)
		along += long


## A lit board of number `id` at `at`, `half` metres to each side along `d`, from `high.x` to `high.y` metres over the street as it is seen from close.
func sign(at: Vector2, d: Vector2, half: float, high: Vector2, id: float, cut: float, whose: PackedFloat32Array) -> void:
	var road := _road_at(at, look.road_half + look.mirror_sign)
	if not road.is_empty() and high.x < look.mirror_high:
		_add(SIGN, at, Vector2(d.y, -d.x), half, high, Vector2(id, 0.0), cut, whose, road)


## A street lamp over `at`.
func lamp(at: Vector2) -> void:
	var road := _road_at(at, look.road_half)
	if not road.is_empty():
		_add(LAMP, at, Vector2.DOWN, 1.0, Vector2(0.0, look.lamp_high), Vector2.ZERO, 0.0, PackedFloat32Array([0, 0, 0, 0]), road)


## The stretch of the nearest street within `reach` metres of `at`, as two world points; empty: there is none.
func _road_at(at: Vector2, reach: float) -> PackedFloat32Array:
	var least := reach
	var best := PackedFloat32Array()
	for line in _lines:
		for k in line.size() - 1:
			var on := Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1])
			var far := on.distance_to(at)
			if far >= least or line[k].distance_to(line[k + 1]) < 1.0:
				continue
			least = far
			best = PackedFloat32Array([line[k].x, line[k].y, line[k + 1].x, line[k + 1].y])
	for i in best.size():
		best[i] *= look.metre
	return best


func _add(what: float, at: Vector2, out: Vector2, half: float, high: Vector2, id: Vector2, cut: float, whose: PackedFloat32Array, road: PackedFloat32Array) -> void:
	var first := _verts.size()
	for uv: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
		_verts.append(Vector3(at.x, UP, at.y) * look.metre)
		_normals.append(Vector3(out.x, 0.0, out.y))
		_colors.append(Color(look.pavement, cut))  # only its alpha is read
		_uv.append(uv)
		_uv2.append(id)
		_what.append_array([what, half, high.x, high.y])
		_whose.append_array(whose)
		_road.append_array(road)
	_index.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


## All of them, four points each.
func mesh() -> ArrayMesh:
	var out := ArrayMesh.new()
	if _index.is_empty():
		return out
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _verts
	a[Mesh.ARRAY_NORMAL] = _normals
	a[Mesh.ARRAY_COLOR] = _colors
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_CUSTOM0] = _what
	a[Mesh.ARRAY_CUSTOM1] = _whose
	a[Mesh.ARRAY_CUSTOM2] = _road
	a[Mesh.ARRAY_INDEX] = _index
	var four := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (four << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (four << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (four << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
	return out
