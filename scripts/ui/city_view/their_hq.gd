class_name TheirHq
extends Node3D
## Their HQ as a building in the browser city: THE GENOME CORE (the art kit's double helix) with what stands round it (`GenomeCoreMesher`), the
## avenue that leads to its gate and the wet road. Put it into a stage's world
## with `CityViewGround.put_hq`. It shows what it is told: which powers still burn, how high whose light stands, whether the gate is open.
##
## Order of use: `clear_ground` on a copy of the city before the stage builds it, then `put_hq`, then the setters. The meshes are kept for
## the session (`forget` lets them go).

const WALLS := preload("res://shaders/city_view/their_hq.gdshader")
const ROAD := preload("res://shaders/city_view/their_street.gdshader")
const HELIX := "res://assets/city/hq_compounds/solace/solace_compound.glb"
const CORP := &"solace"
## Metres in one unit of the kit's model.
const KIT_METRES := 10.0
## How bright each part of the helix burns in this city, whose picture is brighter than the kit's own page: rooms and rings up, the skin stays black glass.
const GAINS := {"hq_sx_win": 3.0, "hq_sx_office": 1.6, "hq_sx_neon": 1.7, "hq_sx_skin": 0.8}
## The skin darker and the rooms behind it brighter than on the kit's page.
const SKIN := {&"albedo_k": 0.07, &"back_k": 0.75, &"glow_k": 0.012}
## How finely the letters of a name are drawn (px of the glyph, not a size on the screen).
const LETTER_PX := 160
## The name of a power on its board: a letter's size against the board's height, and how bright it burns.
const NAME_SIZE := 0.62
const NAME_BRIGHT := 1.7
## How far a name's letters go towards white.
const NAME_HOT := 0.1
## Where it stands in the browser city (metres) and how it is turned: the avenue runs from its gate towards our side.
const FOOT := Vector2(-3141, -950)
const TURN := PI * 0.25 + 0.33
## Metres round its middle, and beside the avenue's middle, that belong to it.
const YARD := 214.0
const SIDE := TheirAvenueMesher.HALF + TheirAvenueMesher.DEEP

## Farther than any block (metres).
const FAR := 20000.0

static var _kept: Array[Mesh] = []

## The materials that also need the city's light (`CityViewGround` keeps them with its own).
var materials: Array[ShaderMaterial] = []
var _metre := 0.1
var _names: Array[Label3D] = []
var _levels: Array[float] = []
var _tops := Vector2(1e6, -1)


func _init(metre: float) -> void:
	_metre = metre
	name = "TheirHq"
	if _kept.is_empty():
		_kept = [GenomeCoreMesher.new(metre).mesh(), TheirAvenueMesher.new(metre).mesh(), TheirAvenueMesher.road(metre)]
	position = Vector3(FOOT.x, 0, FOOT.y) * metre
	rotation.y = TURN
	var walls := _material(WALLS)
	for m in _kept:
		_put(m, walls)
	_put(_kept[2], _material(ROAD))
	_helix()
	for i in GenomeCoreMesher.POWERS:
		_names.append(_name(i))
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
	for i in GenomeCoreMesher.POWERS:
		list.append(levels[i] if i < levels.size() else 0.0)
	_levels.assign(list)
	_all(&"powers", list)
	_burn()


## What the five powers are called, from the lowest board up; the boards say it. A board without a name shows its sign.
func set_names(names: Array[String]) -> void:
	var named := PackedFloat32Array()
	for i in _names.size():
		_names[i].text = names[i] if i < names.size() else ""
		named.append(0.0 if _names[i].text.is_empty() else 1.0)
		var wide := Palette.display().get_string_size(_names[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, _names[i].font_size).x * _names[i].pixel_size
		_names[i].scale = Vector3(minf(1.0, GenomeCoreMesher.BOARD.x * 1.76 * _metre / maxf(wide, 0.001)), 1, 1)
	_all(&"named", named)


## Their light burns up to `theirs` metres, ours has climbed to `ours` (-1: nowhere); `roof`: our line on the roof's edge.
func set_light(theirs: float, ours: float, roof := false) -> void:
	_tops = Vector2(theirs, ours)
	_all(&"their_top", theirs)
	_all(&"our_top", ours)
	_all(&"roof_ours", 1.0 if roof else 0.0)
	_burn()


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


## The names burn in what their boards burn in.
func _burn() -> void:
	for i in _names.size():
		var up := GenomeCoreMesher.board(i).y
		var level := _levels[i] if i < _levels.size() else 0.0
		var c := Palette.HQ_BOARD_OUT
		if up < _tops.y:
			c = Palette.HQ_OURS[i].lerp(Palette.NO_TINT, NAME_HOT) * NAME_BRIGHT
		elif up < _tops.x and level > 0.0:
			c = Palette.HQ_WARN.lerp(Palette.NO_TINT, NAME_HOT) * NAME_BRIGHT * level
		c.a = 1.0
		_names[i].modulate = c


## The kit's helix in this city's light.
func _helix() -> void:
	var node := (load(HELIX) as PackedScene).instantiate() as Node3D
	node.name = "Helix"
	node.scale = Vector3.ONE * KIT_METRES * _metre
	node.rotation_degrees.y = GenomeCoreMesher.TURNED
	var mats := HqSolaceMaterials.apply(node, CORP, HqCompoundStage.manifest(CORP))
	add_child(node)
	for key: String in mats:
		var m := mats[key] as ShaderMaterial
		if m == null:
			continue
		m.set_shader_parameter(&"core_on", 1.0)
		m.set_shader_parameter(&"core_at", position)
		m.set_shader_parameter(&"core_metre", _metre)
		m.set_shader_parameter(&"core_gain", GAINS.get(key, 1.0))
		if key == "hq_sx_skin":
			for own: StringName in SKIN:
				m.set_shader_parameter(own, SKIN[own])
		materials.append(m)


func _name(i: int) -> Label3D:
	var n := Label3D.new()
	n.name = "Power%d" % i
	n.font = Palette.display()
	n.font_size = LETTER_PX
	n.outline_size = 0
	n.pixel_size = GenomeCoreMesher.BOARD.y * 2.0 * NAME_SIZE * _metre / n.font_size
	n.position = (GenomeCoreMesher.board(i) + Vector3(0, 0, 0.6)) * _metre
	add_child(n)
	return n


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
