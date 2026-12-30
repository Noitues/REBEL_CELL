class_name RaidBoardBoxes
extends Node3D
## Containers that are dropped on a street: they fall, bounce once, crack the road and stay. View only; RaidBoardProps says where a street is
## and how a thing lies across it.

const BOX := preload("res://assets/raid/props/container.glb")
const SHADE := preload("res://shaders/raid_board/raid_shade.gdshader")
const UNDER := preload("res://shaders/raid_board/raid_pool.gdshader")
## Its shadow while it hangs over them is drawn over the units and under the dust.
const SHADE_ORDER := 11
## A container's one bounce: seconds, metres.
const HOP := 0.16
const HOP_HIGH := 2.5
## Its shadow lies so far (share of its height) to the lower right once it is down, as the city's do.
const THROWN := 0.16
const LIES := 0.55

var look: RaidBoardLookData
## Street -> {node, t: seconds until it is down, less than 0 when it is, shade}.
var down: Dictionary = {}
var _props: RaidBoardProps
var _model: RaidBoardModel


func _init(p_look: RaidBoardLookData, p_props: RaidBoardProps) -> void:
	look = p_look
	_props = p_props
	name = "Boxes"


func open(p_model: RaidBoardModel) -> void:
	_model = p_model
	for c in get_children():
		c.queue_free()
	down.clear()


## The containers of frame `f` that are not in the street yet come down, one after another: the first is the one that was dropped.
func show_frame(f: Dictionary, jump: bool) -> void:
	var late := 0
	var there := {}
	for q: float in f["containers"]:
		var e := int(q)
		there[e] = true
		if down.has(e):
			continue
		down[e] = {"spot": RaidBoardDrops.spot(_model, e, look.number(&"DROP_IN")), "node": _container(e), "t": 0.0 if jump else look.drop_seconds + look.drop_next * late}
		late += 1
		if jump:
			_props.debris.crack(e, _props.world(spot(e)), true)
		_fall(e, 0.0)
	for e: int in down.keys():
		if not there.has(e):
			(down[e]["node"] as Node).queue_free()
			_lift_shade(down[e])
			_props.debris.heal(e)
			down.erase(e)


## Where container `e` lies (city metres).
func spot(e: int) -> Vector2:
	return down[e]["spot"]


## City points along the containers that are down or about to be: what lies on the road makes room there.
func ground() -> Array:
	var out: Array = []
	for e: int in down:
		if float(down[e]["t"]) > look.number(&"DROP_FALLS"):
			continue
		var way := _box_way(e).x
		for i: float in [-0.4, 0.0, 0.4]:
			out.append(spot(e) + Vector2(way.x, way.z) * look.box_size.x * _props.bulk * i)
	return out


## The same in the world.
func at(e: int) -> Vector3:
	return _props.world(spot(e)) + _props.ahead()


## Container `e` falls on. First only its shadow is there, and grows; then it comes through the top of the picture, bounces once and throws up stones.
func _fall(e: int, delta: float) -> void:
	var q: Dictionary = down[e]
	var was: float = q["t"]
	q["t"] = was - delta
	var t: float = q["t"]
	var up := clampf(t / look.number(&"DROP_FALLS"), 0.0, 1.0)
	var node: Node3D = q["node"]
	var hop := clampf(-t / HOP, 0.0, 1.0)
	node.visible = up < 1.0
	var tilt := Basis(Vector3(1.0, 0.0, 0.5).normalized(), look.box_tilt * (hop if up <= 0.0 else -0.6))
	node.basis = (tilt * _box_way(e)).scaled(Vector3.ONE * look.box_size.y * _props.bulk * look.metre)
	node.position = at(e) + Vector3.UP * look.metre * (look.drop_high * (1.0 - (1.0 - up) * (1.0 - up)) + HOP_HIGH * sin(PI * hop) - look.box_size.y * _props.bulk * look.box_sunk * float(up <= 0.0))
	_shade(e, q)
	if was > 0.0 and up <= 0.0:
		var middle := _props.world(spot(e))
		_props.debris.crack(e, middle, false)
		_props.debris.flash(middle, 1.0)
		_props.debris.throw(at(e), look.chunks, "BOX")
		_props.debris.dust(at(e))


## The shadow of container `q` of street `e` as it is now: it opens before the container is seen.
func _shade(e: int, q: Dictionary) -> void:
	if not q.has("shade"):
		q["shade"] = _shade_of()
	var t: float = q["t"]
	var there := 1.0 - clampf((t - look.number(&"DROP_FALLS")) / look.number(&"DROP_SHADE"), 0.0, 1.0)
	var shade: MeshInstance3D = q["shade"]
	var way := _box_way(e).x
	var size := Vector2(look.box_size.x, look.box_size.z) * _props.bulk * look.metre * lerpf(look.number(&"DROP_SHADE_FROM"), 1.0, smoothstep(0.0, 1.0, there))
	shade.visible = there > 0.0
	shade.basis = Basis(Vector3.UP, atan2(-way.z, way.x)).scaled(Vector3(size.x, 1.0 if t <= 0.0 else look.body_high * _props.bulk * look.metre * look.number(&"DROP_SHADE_HIGH"), size.y))
	shade.position = at(e) + Vector3(0, shade.basis.y.length() * 0.5 * float(t > 0.0), 0) + (_props.facing.x * Vector3(1, 0, 1) + _props.facing.z * Vector3(1, 0, 1)).normalized() * look.box_size.y * _props.bulk * look.metre * THROWN * float(t <= 0.0)
	var mat := shade.material_override as ShaderMaterial
	if t > 0.0:
		mat.set_shader_parameter(&"strength", look.number(&"DROP_DARK"))
	elif mat.shader != UNDER:  # it stands: its shadow lies on the road
		mat.shader = UNDER
		var flat := PlaneMesh.new()
		flat.size = Vector2.ONE
		shade.mesh = flat
		mat.render_priority = RaidBoardProps.ORDER - 1
		mat.set_shader_parameter(&"strength", 0.0)
		mat.set_shader_parameter(&"span", 0.56)
		mat.set_shader_parameter(&"shade", LIES)


func _shade_of() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = SHADE
	mat.render_priority = SHADE_ORDER
	node.material_override = mat
	add_child(node)
	return node


func _lift_shade(q: Dictionary) -> void:
	if q.has("shade"):
		(q["shade"] as Node).queue_free()
		q.erase("shade")


## A steel container that has seen some use. It lies askew over street `e`.
func _container(e: int) -> MeshInstance3D:
	var node := _props.model_of(self, "Container%d" % e, "box", BOX, look.box_size.y)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.75)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"paint_all", look.box_paint)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"stain", look.rust)
	return node


## How it lies: askew, and flat on the street once the camera is down there.
func _box_way(e: int) -> Basis:
	return _props.over_street(e) * Basis.from_euler(Vector3(0, look.box_askew * (1.0 if e % 2 == 0 else -1.0), 0.03))


func advance(delta: float) -> void:
	for e: int in down:
		_fall(e, delta)
