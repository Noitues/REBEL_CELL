class_name TheirHq
extends Node3D
## Their HQ as a building in the browser city: the tower, the avenue that leads to its gate and the wet road. Put it into a stage's world
## with `CityViewStage.put_hq`. It shows what it is told: which powers still burn, how high whose light stands, whether the gate is open.
##
## Order of use: `clear_ground` on a copy of the city before the stage builds it, then `put_hq`, then the setters. The meshes are kept for
## the session (`forget` lets them go).

const WALLS := preload("res://shaders/city_view/their_hq.gdshader")
const ROAD := preload("res://shaders/city_view/their_street.gdshader")
## Where it stands in the browser city (metres) and how it is turned: the avenue runs from its gate towards our side.
const FOOT := Vector2(-3141, -950)
const TURN := PI * 0.25 + 0.33
## Metres round its middle, and beside the avenue's middle, that belong to it.
const YARD := 214.0
const SIDE := TheirAvenueMesher.HALF + TheirAvenueMesher.DEEP

## Farther than any block (metres).
const FAR := 20000.0

static var _kept: Array[Mesh] = []

## The materials that also need the city's light (`CityViewStage` keeps them with its own).
var materials: Array[ShaderMaterial] = []
var _metre := 0.1


func _init(metre: float) -> void:
	_metre = metre
	name = "TheirHq"
	if _kept.is_empty():
		_kept = [TheirTowerMesher.new(metre).mesh(), TheirAvenueMesher.new(metre).mesh(), TheirAvenueMesher.road(metre)]
	position = Vector3(FOOT.x, 0, FOOT.y) * metre
	rotation.y = TURN
	var walls := _material(WALLS)
	for m in _kept:
		_put(m, walls)
	_put(_kept[2], _material(ROAD))
	set_powers([true, true, true, true, true])


## Lets the kept meshes go.
static func forget() -> void:
	_kept = []


## `city` with the ground under the tower and its avenue free of houses: a copy, the given one is not touched.
static func clear_ground(city: RaidBoardCity) -> RaidBoardCity:
	var out := RaidBoardCity.new()
	for key: String in ["corners", "courses", "kinds", "ends", "footprints", "heights", "river", "decks"]:
		out.set(key, city.get(key))
	var taken := [_square(-YARD, YARD, YARD), _square(0.0, TheirAvenueMesher.TO + 10.0, SIDE)]
	for block in city.blocks:
		var left: Array[PackedVector2Array] = [block]
		if PencilShapes.bounds(block).intersects(PencilShapes.bounds(taken[0]).merge(PencilShapes.bounds(taken[1]))):
			left = []
			for side: float in [-1.0, 1.0]:  # halved along the avenue's middle first, so that no hole is left in a block
				var half := PackedVector2Array([spot(-FAR, 0), spot(-FAR, side * FAR), spot(FAR, side * FAR), spot(FAR, 0)])
				for poly in Geometry2D.intersect_polygons(block, half):
					var rest: Array[PackedVector2Array] = [poly]
					for hole: PackedVector2Array in taken:
						var next: Array[PackedVector2Array] = []
						for q in rest:
							next.append_array(Geometry2D.clip_polygons(q, hole))
						rest = next
					left.append_array(rest)
		out.blocks.append_array(left)
	return out


## The city point `along` metres down the avenue from the tower's middle and `side` metres to the right as one looks at the gate.
static func spot(along: float, side: float = 0.0) -> Vector2:
	return FOOT + Vector2(side, along).rotated(-TURN)


## Which of the boss's five powers still burn.
func set_powers(burning: Array) -> void:
	var levels: Array[float] = []
	for on: bool in burning:
		levels.append(1.0 if on else 0.0)
	set_levels(levels)


## How bright each power burns, from the lowest board up: 0 out, 1 as ever, more: it flares.
func set_levels(levels: Array[float]) -> void:
	var list := PackedFloat32Array()
	for i in TheirTowerMesher.STOREYS:
		list.append(levels[i] if i < levels.size() else 0.0)
	_all(&"powers", list)


## Their light burns up to `theirs` metres, ours has climbed to `ours` (-1: nowhere); `roof`: our line on the roof's edge.
func set_light(theirs: float, ours: float, roof := false) -> void:
	_all(&"their_top", theirs)
	_all(&"our_top", ours)
	_all(&"roof_ours", 1.0 if roof else 0.0)


## How far the gate stands open, 0 to 1.
func set_gate(open: float) -> void:
	_all(&"gate_open", open)


## The boss's colour, and which crest it bears (0 to 4).
func set_boss(color: Color, crest: int) -> void:
	_all(&"corp", color)
	_all(&"crest", crest)


## The world point of `p`, given in the tower's own frame (metres: right, up, down the avenue).
func world(p: Vector3) -> Vector3:
	return transform * (p * _metre)


func _all(key: StringName, value: Variant) -> void:
	for m in materials:
		m.set_shader_parameter(key, value)


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	materials.append(m)
	return m


func _put(m: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = m
	node.material_override = material
	add_child(node)
	return node


static func _square(from: float, to: float, side: float) -> PackedVector2Array:
	return PackedVector2Array([spot(from, -side), spot(from, side), spot(to, side), spot(to, -side)])
