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
## One that bars its street reaches so far past both kerbs (share of half the street), and lies nearly square to it.
const PAST_KERB := 1.12
const BAR_ASKEW := 0.07
## It comes down with its far end up (radians), on the truck; between these seconds after the blow that end falls and shuts the last gap.
const PROPPED := 0.2
const DROPS_SHUT := Vector2(0.14, 0.36)
const SHUT_DUST := 0.35

var look: RaidBoardLookData
## Street -> {node, t: seconds until it is down, less than 0 when it is, shade, bars: it lies across, wreck: of the truck under it}.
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
		down[e] = {"spot": RaidBoardDrops.spot(_model, e, look.number(&"DROP_IN")), "node": _container(e), "bars": RaidBoardDrops.bars(_model, e), "way": RaidBoardDrops.way(_model, e, look.number(&"DROP_IN")), "t": 0.0 if jump else look.drop_seconds + look.drop_next * late}
		late += 1
		if down[e]["bars"]:
			down[e]["wreck"] = RaidBoardWreck.new(look)
			add_child(down[e]["wreck"])
		if jump:
			down[e]["t"] = -DROPS_SHUT.y
			_props.debris.crack(e, _props.world(spot(e)), true)
		_fall(e, 0.0)
	for e: int in down.keys():
		if not there.has(e):
			(down[e]["node"] as Node).queue_free()
			if down[e].has("wreck"):
				(down[e]["wreck"] as Node).queue_free()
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
			out.append(spot(e) + Vector2(way.x, way.z) * look.box_size.x * _longer(down[e]) * _props.bulk * i)
	return out


## Both ends of the container of street `e` (city metres).
func ends(e: int) -> PackedVector2Array:
	var way := _box_way(e).x
	var half := Vector2(way.x, way.z).normalized() * look.box_size.x * _longer(down[e]) * _props.bulk * 0.5
	return PackedVector2Array([spot(e) - half, spot(e) + half])


## Where the truck stands whose back it comes down on (city metres).
func truck_at(e: int) -> Vector2:
	return spot(e) - (down[e]["way"] as Vector2) * RaidBoardWreck.BEHIND * look.body_high * look.low_bulk


## So many times its own length is container `q`: one that bars its street goes from kerb to kerb.
func _longer(q: Dictionary) -> float:
	return maxf(1.0, look.road_half * 2.0 * PAST_KERB / (look.box_size.x * _props.bulk)) if q["bars"] else 1.0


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
	var lies := _box_way(e)
	var props_up := 0.0
	if q["bars"]:
		var shut := clampf((-t - DROPS_SHUT.x) / (DROPS_SHUT.y - DROPS_SHUT.x), 0.0, 1.0)
		tilt = Basis(lies.z.normalized(), PROPPED * (1.0 - shut * shut))
		props_up = sin(PROPPED * (1.0 - shut * shut)) * look.box_size.x * _longer(q) * _props.bulk * 0.5
		hop = 0.0
		if was > -DROPS_SHUT.y and t <= -DROPS_SHUT.y:
			var far := ends(e)[1]
			_props.debris.dust(_props.world(far) + _props.ahead(), SHUT_DUST)
			_props.debris.throw(_props.world(far) + _props.ahead(), look.chunks / 4, "BOX")
		var wreck: RaidBoardWreck = q["wreck"]
		wreck.stand(_props.world(truck_at(e)) + _props.ahead(), q["way"], _props.bulk, up <= 0.0)
	node.basis = (tilt * lies * Basis.from_scale(Vector3(_longer(q), 1.0, 1.0))).scaled(Vector3.ONE * look.box_size.y * _props.bulk * look.metre)
	node.position = at(e) + Vector3.UP * look.metre * (look.drop_high * (1.0 - (1.0 - up) * (1.0 - up)) + HOP_HIGH * sin(PI * hop) + props_up - look.box_size.y * _props.bulk * look.box_sunk * float(up <= 0.0))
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
	var size := Vector2(look.box_size.x * _longer(q), look.box_size.z) * _props.bulk * look.metre * lerpf(look.number(&"DROP_SHADE_FROM"), 1.0, smoothstep(0.0, 1.0, there))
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
	if down.has(e) and down[e]["bars"]:
		var into: Vector2 = down[e]["way"]
		var across := Vector3(-into.y, 0.0, into.x).rotated(Vector3.UP, BAR_ASKEW)
		if across.dot(_props.facing.x) < 0.0:
			across = -across
		return Basis(across, Vector3.UP, across.cross(Vector3.UP))
	return _props.over_street(e) * Basis.from_euler(Vector3(0, look.box_askew * (1.0 if e % 2 == 0 else -1.0), 0.03))


func advance(delta: float) -> void:
	for e: int in down:
		_fall(e, delta)
		RaidBoardParts.light_edge((down[e]["node"] as MeshInstance3D).material_override, look.border, _props.low, RaidBoardParts.ROUND, look.box_size.x * look.metre)
