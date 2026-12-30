class_name RaidBoardBoxes
extends Node3D
## Containers that are dropped on a street: they fall, bounce once, crack the road and stay. View only; RaidBoardProps says where a street is
## and how a thing lies across it.

const BOX := preload("res://assets/raid/props/container.glb")
const SHADE := preload("res://shaders/raid_board/raid_pool.gdshader")
## A container's one bounce: seconds, metres.
const HOP := 0.16
const HOP_HIGH := 2.5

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
		down[e] = {"node": _container(e), "t": 0.0 if jump else look.drop_seconds + look.drop_next * late}
		late += 1
		if jump:
			_props.debris.crack(e, _props.world(_model.middle(e)[0]), true)
		_fall(e, 0.0)
	for e: int in down.keys():
		if not there.has(e):
			(down[e]["node"] as Node).queue_free()
			_lift_shade(down[e])
			_props.debris.heal(e)
			down.erase(e)


## Container `e` falls on; it bounces once and throws up stones.
func _fall(e: int, delta: float) -> void:
	var q: Dictionary = down[e]
	var was: float = q["t"]
	q["t"] = was - delta
	var up := clampf(q["t"] / look.drop_seconds, 0.0, 1.0)
	var node: Node3D = q["node"]
	var hop := clampf(-float(q["t"]) / HOP, 0.0, 1.0)
	node.visible = float(q["t"]) <= look.drop_seconds
	var tilt := Basis(Vector3(1.0, 0.0, 0.5).normalized(), look.box_tilt * (hop if up <= 0.0 else -0.6))
	node.basis = (tilt * _box_way(e)).scaled(Vector3.ONE * look.box_size.y * _props.bulk * look.metre)
	node.position = _props.at_street(e) + Vector3.UP * look.metre * (look.drop_high * (1.0 - (1.0 - up) * (1.0 - up)) + HOP_HIGH * sin(PI * hop) - look.box_size.y * _props.bulk * look.box_sunk * float(up <= 0.0))
	if up > 0.0 and node.visible:
		if not q.has("shade"):
			q["shade"] = _shade_of(e)
		var grown := (1.0 - up) * (1.0 - up)  # it gathers as the container comes near
		var shade: MeshInstance3D = q["shade"]
		shade.scale = Vector3(look.box_size.x, 1.0, look.box_size.x * 0.6) * lerpf(0.5, 1.15, grown) * _props.bulk * look.metre
		(shade.material_override as ShaderMaterial).set_shader_parameter(&"shade", lerpf(0.25, 0.85, grown))
	else:
		if not q.has("shade"):
			q["shade"] = _shade_of(e)
		var under: MeshInstance3D = q["shade"]  # it stands in its own shadow
		under.scale = Vector3(look.box_size.x, 1.0, look.box_size.x * 0.62) * 0.8 * _props.bulk * look.metre
		(under.material_override as ShaderMaterial).set_shader_parameter(&"shade", 0.6 * float(node.visible))
	if was > 0.0 and up <= 0.0:
		var at := _props.at_street(e)
		_props.debris.crack(e, _props.world(_model.middle(e)[0]), false)
		_props.debris.flash(_props.world(_model.middle(e)[0]), 1.0)
		_props.debris.throw(at, look.chunks, "BOX")
		_props.debris.dust(at)


## The shadow on the street under a container that is still in the air.
func _shade_of(e: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 2.0
	node.mesh = flat
	var mat := ShaderMaterial.new()
	mat.shader = SHADE
	mat.render_priority = RaidBoardProps.ORDER - 1
	mat.set_shader_parameter(&"strength", 0.0)
	mat.set_shader_parameter(&"span", 0.56)
	node.material_override = mat
	node.position = _props.at_street(e)
	var across := _props.over_street(e).x
	node.rotation.y = atan2(-across.z, across.x)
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
