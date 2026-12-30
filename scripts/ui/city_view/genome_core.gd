class_name GenomeCore
extends Node3D
## THE GENOME CORE, Solace's HQ: the one double helix of the game. Its origin is the middle of its foot, on the ground; put it at `SITE`.
## The boss's five powers are its five lengths, from the foot up. It shows what it is told.

const MODEL := preload("res://assets/city/hq_compounds/solace/solace_compound.glb")
const POWER := preload("res://shaders/city_view/genome_core_power.gdshader")
const BEAM := preload("res://shaders/city_view/genome_core_beam.gdshader")
const CORP := &"solace"
const POWERS := 5
## Where it stands in the browser city (metres: east, south).
const SITE := Vector2(-3141, -950)
## The model was made for a city of this many units a metre.
const MODEL_METRE := 0.1
## Metres above its foot: where the lowest length begins and the highest ends (the ring), and how wide the helix is.
const FROM := 23.0
const TOP := 885.0
const WIDE := 246.0

var look: GenomeCoreLookData
var _metre := MODEL_METRE
var _levels := PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0])
var _power := ShaderMaterial.new()
var _beam := ShaderMaterial.new()
var _lit: Array[ShaderMaterial] = []


## `metre`: how many units of the scene one metre is.
func _init(metre := MODEL_METRE, p_look: GenomeCoreLookData = null) -> void:
	name = "GenomeCore"
	look = p_look if p_look != null else load(GenomeCoreLookData.CONFIG_PATH) as GenomeCoreLookData
	_metre = metre
	position = Vector3(SITE.x, 0, SITE.y) * metre
	var body := MODEL.instantiate() as Node3D
	body.scale = Vector3.ONE * metre / MODEL_METRE
	HqSolaceMaterials.apply(body, CORP, HqCompoundStage.manifest(CORP))
	_power.shader = POWER
	_power.set_shader_parameter(&"body", Vector2(FROM, TOP) * MODEL_METRE)
	_power.set_shader_parameter(&"left", look.out)
	_power.set_shader_parameter(&"burns", look.burns)
	_power.set_shader_parameter(&"cut", Vector3(look.gap * MODEL_METRE, look.edge * MODEL_METRE, look.front))
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = _power
	add_child(body)
	_add_beam()
	set_levels([1.0, 1.0, 1.0, 1.0, 1.0])


## The metres above its foot where length `i` (0 the lowest) begins and ends.
static func length_of(i: int) -> Vector2:
	var each := (TOP - FROM) / POWERS
	return Vector2(FROM + each * i, FROM + each * (i + 1))


## Which of the boss's five powers still burn, from the foot up.
func set_powers(burning: Array) -> void:
	var levels: Array[float] = []
	for i in POWERS:
		levels.append(1.0 if i < burning.size() and burning[i] else 0.0)
	set_levels(levels)


## How far each power burns, from the foot up: 0 out, 1 as ever, between: it has run that far up its length; above 1: it flares.
func set_levels(levels: Array[float]) -> void:
	for i in POWERS:
		_levels[i] = maxf(0.0, levels[i]) if i < levels.size() else 0.0
	_power.set_shader_parameter(&"levels", _levels)
	_beam.set_shader_parameter(&"power", strength())
	for m in _lit:
		_tell(m)


## The same call as the city view's tower: which powers burn. It has no gate of its own, `_gate` changes nothing.
func show_state(bars: Array[bool], _gate: float) -> void:
	set_powers(bars)


## How much of its light is left, 0 to 1: that of its beam and on the houses round it.
func strength() -> float:
	var sum := 0.0
	for l in _levels:
		sum += minf(l, 1.0)
	return sum / POWERS


## Its light falls on what `material` draws, from now on. The material's shader includes `genome_core_glow.gdshaderinc` and adds `core_glow()`.
func light_up(material: ShaderMaterial) -> void:
	_lit.append(material)
	material.set_shader_parameter(&"core_light", look.light)
	material.set_shader_parameter(&"core_on", Vector2(look.on_roofs, look.on_walls))
	_tell(material)


func _tell(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"core_at", Vector4(position.x, position.z, look.reach * _metre, strength()))


func _add_beam() -> void:
	var ray := QuadMesh.new()
	ray.size = look.beam_size * _metre
	ray.center_offset = Vector3(0, ray.size.y * 0.5, 0)
	_beam.shader = BEAM
	_beam.set_shader_parameter(&"light", look.light)
	_beam.set_shader_parameter(&"foot", look.beam_foot)
	_beam.set_shader_parameter(&"strength", look.beam_strength)
	var node := MeshInstance3D.new()
	node.name = "Beam"
	node.mesh = ray
	node.material_override = _beam
	node.position.y = TOP * _metre
	node.extra_cull_margin = ray.size.x  # it turns to the eye in its shader
	add_child(node)
