class_name RaidBoardFlames
extends Node3D
## Fire that is there for a moment, for when the camera is down in the street: a low one that runs along a line, a tall one that goes up at one place.
## The flames themselves are those of a burning street (raid_flame.gdshader).

const FLAME := preload("res://shaders/raid_board/raid_flame.gdshader")
const ORDER := RaidBoardEffects.OVER + 2
## A flame's card is this wide (shares of its height).
const WIDE := 0.8
## The shader draws flames of a street so many times lower than their cards, up close.
const LOW := 0.42
## The last so much of its life a fire dies down.
const DIES := 0.45
## One is great, the next ones small or middling, and so on (shares of the height asked for).
const UNEVEN: Array[float] = [1.45, 0.55, 0.8, 0.4, 1.1, 0.5]

var look: RaidBoardLookData
var _fires: Array[Dictionary] = []  # {node, mat, t, lives}


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Flames"


func clear() -> void:
	for q in _fires:
		(q["node"] as Node).queue_free()
	_fires.clear()


## Fire is on.
func burns() -> bool:
	return not _fires.is_empty()


## Low flames run along `way` (city metres) in `takes` seconds, about `high` world units high, and are gone `lives` seconds after they set off; `each` metres one.
func run(way: PackedVector2Array, takes: float, high: float, lives: float, each: float) -> void:
	var long := PencilShapes.length_of(way)
	var list: Array[Array] = []
	for i in maxi(2, ceili(long / each)):
		var d := long * i / maxf(1.0, ceili(long / each) - 1.0)
		var p := RaidBoardMarks.along(way, d) + Vector2(RaidBoardEffects.luck(i + 3) - 0.5, RaidBoardEffects.luck(i + 17) - 0.5) * each
		list.append([p, high * UNEVEN[i % UNEVEN.size()] * lerpf(0.85, 1.15, RaidBoardEffects.luck(i + 5)), takes * d / maxf(1.0, long)])
	_light(list, lives, 0.0)


## A blast goes up round city point `at`, `wide` metres to each side and up to `high` world units high, and is gone in `lives` seconds.
func burst(at: Vector2, wide: float, high: float, lives: float, count: int) -> void:
	var list: Array[Array] = []
	for i in count:
		var out := sqrt(float(i) / count)
		list.append([at + Vector2.RIGHT.rotated(i * 2.4) * wide * out, high * lerpf(1.0, 0.6, out) * UNEVEN[i % UNEVEN.size()] * lerpf(0.85, 1.15, RaidBoardEffects.luck(i + 9)), 0.0])
	_light(list, lives, look.metre)


## `list`: [city point, height, seconds until the fire is there]; `before` = so far (world units) it is drawn before what stands there.
func _light(list: Array[Array], lives: float, before: float) -> void:
	if Settings.reduce_motion or Settings.reduce_effects:
		return
	var eye := look.yaw_deg + look.low_turn
	var toward := Vector2(-cos(deg_to_rad(eye)), sin(deg_to_rad(eye)))
	list.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).dot(toward) < (b[0] as Vector2).dot(toward))  # the nearer over the farther
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = card
	GlLight.fill(mm, list.size())
	for i in list.size():
		var p: Vector2 = list[i][0]
		var h: float = float(list[i][1]) / LOW
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(h * WIDE, h, 1.0)), Vector3(p.x * look.metre, 0.3, p.y * look.metre)))
		mm.set_instance_custom_data(i, Color(list[i][2], RaidBoardEffects.luck(i + 5) * 0.9, 0.0, 0.0))
	var mat := ShaderMaterial.new()
	mat.shader = FLAME
	mat.render_priority = ORDER
	mat.set_shader_parameter(&"bulk", look.low_bulk)
	mat.set_shader_parameter(&"near_size", Vector3(LOW, 1.3, 0.1))
	mat.set_shader_parameter(&"flare_low", 1.0)
	mat.set_shader_parameter(&"flare_rest", 1.0)
	mat.set_shader_parameter(&"over", before)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	_fires.append({"node": node, "mat": mat, "t": 0.0, "lives": lives})


func advance(delta: float) -> void:
	for q in _fires:
		q["t"] = float(q["t"]) + delta
		var mat: ShaderMaterial = q["mat"]
		mat.set_shader_parameter(&"front", q["t"])
		mat.set_shader_parameter(&"out_share", smoothstep(1.0 - DIES, 1.0, float(q["t"]) / float(q["lives"])))
		if float(q["t"]) >= float(q["lives"]):
			(q["node"] as Node).queue_free()
	_fires = _fires.filter(func(q: Dictionary) -> bool: return float(q["t"]) < float(q["lives"]))
