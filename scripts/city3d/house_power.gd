class_name HousePower
extends RefCounted
## How a run ends (storyboards D3 / D4): whose lights burn in ONE house of the netrun street. It finds every material of the built
## street that can lie on the house (walls, facade kits, signs, rooms) and drives `house_power.gdshaderinc` on them. View glue: it
## changes no game state, and `clear` puts the street back as it was.

const PARAM := &"hp_box"

## The house on plan (x, -z) with the pad its signs and facade kits stand out by.
var plan := Rect2()
## Ground and roof (world y, BU).
var ground := 0.0
var roof := 0.0
var _mats: Array[ShaderMaterial] = []
var _look: RunEndLookData = null
var _seen: Dictionary = {}


## `room` = the frame of a room of the house (`StreetRoomKit.frame_of`): signs and kits stand out of that wall only.
## The lights of building `bid` in the street of `rig` (built and prepared). Null when the city has no such building.
static func of(rig: RouteRig, bid: String, look: RunEndLookData, room: Dictionary) -> HousePower:
	if rig == null or rig.view == null or not rig.data.bid_prisms.has(bid):
		return null
	var out := HousePower.new()
	out._look = look
	var x := Vector2(INF, -INF)
	var y := Vector2(INF, -INF)
	out.ground = INF
	for n: int in rig.data.bid_prisms[bid]:
		var pr: Dictionary = rig.view.model.prisms[n]
		for q: Vector2 in pr["poly"]:
			x = Vector2(minf(x.x, q.x), maxf(x.y, q.x))
			y = Vector2(minf(y.x, -q.y), maxf(y.y, -q.y))
		out.ground = minf(out.ground, float(pr["y0"]))
		out.roof = maxf(out.roof, float(pr["y0"]) + float(pr["h"]))
	out.plan = Rect2(x.x, y.x, x.y - x.x, y.y - y.x).grow(look.house_side)
	if room.has("t"):
		var d := -(room["t"] as Vector2) * look.house_pad
		out.plan = out.plan.merge(Rect2(out.plan.position + d, out.plan.size))
	out._collect(rig.view.building_material())
	for root: Node in [rig.frontage.root if rig.frontage != null else null, rig.dressing.root if rig.dressing != null else null]:
		if root != null:
			out._walk(root)
	for id: String in rig.room_ids():
		out._walk(rig.room_mesh(id))
	out._setup()
	return out


## `theirs` and `ours`: the share of the height, from the ground, where the corporation's lights and where our own burn.
func set_shares(theirs: float, ours: float) -> void:
	var h := roof - ground
	var z := Vector4(ground, _look.floor_bu, ground + h * theirs, ground + h * ours)
	for m in _mats:
		m.set_shader_parameter(&"hp_z", z)


## What is left (0 .. 1) of the windows of every other house.
func set_rest(share: float) -> void:
	for m in _mats:
		m.set_shader_parameter(&"hp_rest", share)


## The street as it was before.
func clear() -> void:
	set_rest(1.0)
	for m in _mats:
		m.set_shader_parameter(PARAM, Vector4())


## How many materials follow this house (tests).
func material_count() -> int:
	return _mats.size()


func _setup() -> void:
	var warm := PackedVector3Array()
	for c: Color in _look.warm_windows:
		warm.append(_lin(c))
	for m in _mats:
		m.set_shader_parameter(PARAM, Vector4(plan.position.x, plan.position.y, plan.end.x, plan.end.y))
		m.set_shader_parameter(&"hp_warm", warm)
		m.set_shader_parameter(&"hp_gain", _look.window_gain)
		m.set_shader_parameter(&"hp_out", _look.out_share)
	set_shares(1.0, 0.0)


static func _lin(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


func _walk(n: Node) -> void:
	var gi := n as GeometryInstance3D
	if gi != null:
		_collect(gi.material_override)
		var mesh: Mesh = null
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			mesh = (gi as MultiMeshInstance3D).multimesh.mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				_collect(mesh.surface_get_material(i))
				if gi is MeshInstance3D:
					_collect((gi as MeshInstance3D).get_surface_override_material(i))
	for c in n.get_children():
		_walk(c)


func _collect(m: Material) -> void:
	var sm := m as ShaderMaterial
	if sm == null or sm.shader == null or _seen.has(sm):
		return
	_seen[sm] = true
	for u: Dictionary in sm.shader.get_shader_uniform_list():
		if String(u["name"]) == String(PARAM):
			_mats.append(sm)
			return
