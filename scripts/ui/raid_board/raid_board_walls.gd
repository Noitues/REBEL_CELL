class_name RaidBoardWalls
extends Node3D
## The roadblocks as barricades in the street: they come and go with the frame, are shoved by each blow of a ram and burst at the last one.
## View only; RaidBoardProps says where a street is and how a thing lies across it.

const WALL := preload("res://assets/raid/props/roadblock.glb")
## The wreck a GARAGE chains behind every one of them: how long (heights of a roadblock), how far behind, how far its nose is turned (radians).
const WRECK := preload("res://assets/raid/props/car.glb")
const WRECK_LONG := 1.5
const WRECK_BACK := 1.05
const WRECK_TURN := 1.2
## How far (metres) it is shoved as the roadblock breaks, and for how long (seconds).
const WRECK_SHOVED := 14.0
const SHOVING := 0.35
## The lamp that is left when one is broken: when it blinks (seconds since the crash) before it dies, how long each time, its size (metres).
const BLINKS: Array[float] = [0.95, 1.2]
const BLINK := 0.13
const LAMP := 1.5
## Stones a blow at a roadblock throws.
const RAM_STONES := 5

var look: RaidBoardLookData
## Street -> its barricade.
var standing: Dictionary = {}
var _props: RaidBoardProps
var _model: RaidBoardModel
var _blows: Dictionary = {}  # street -> the way of the blow that breaks its roadblock (world)
var _due: Dictionary = {}  # street -> seconds until its roadblock breaks
var _rammed: Dictionary = {}  # street -> the way it is shoved
var _t := 0.0
## Seconds from a frame to the crash in it (RaidBoardRams says so).
var ram_after := 0.0
## The lamps of the truck that rams one: world x, z and the way they shine, each (RaidBoardRams says so).
var headlights := PackedVector4Array()
var _still := -1  # the street whose roadblock is not shoved: the truck backs up for its last blow
var _wrecks: Dictionary = {}  # street -> the wreck behind its roadblock
var _shoved: Array[Dictionary] = []  # wrecks of broken ones: {node, way, from, t}
var _lamp: MeshInstance3D
var _lamp_t := INF


func _init(p_look: RaidBoardLookData, p_props: RaidBoardProps) -> void:
	look = p_look
	_props = p_props
	name = "Walls"
	ram_after = look.ram_charge


func open(p_model: RaidBoardModel) -> void:
	_model = p_model
	for c in get_children():
		c.queue_free()
	for d: Dictionary in [standing, _rammed, _due, _wrecks]:
		d.clear()
	_shoved.clear()
	_still = -1
	headlights.clear()
	_lamp = null
	_lamp_t = INF


## The roadblocks of frame `f`, that came after `before`: new ones stand, those a ram has broken wait for its last blow.
func show_frame(f: Dictionary, before: Dictionary, jump: bool) -> void:
	var stands := {}
	for q in _shoved.filter(func(w: Dictionary) -> bool: return float(w["t"]) > SHOVING):
		(q["node"] as Node).queue_free()
		_shoved.erase(q)
	for e: float in f["roadblocks"]:
		if (_model.data["steel"] as Array).has(e):
			continue  # a gate, not a roadblock
		stands[int(e)] = true
		if not standing.has(int(e)):
			standing[int(e)] = _barricade(int(e))
	_rammed.clear()
	for u: Dictionary in f["units"]:
		if int(u["smash"]) >= 0 and not u["out"]:
			var way := _model.middle(int(u["smash"]))[0] - _model.corners[int(u["corner"])]
			_rammed[int(u["smash"])] = Vector3(way.x, 0, way.y).normalized()
	for e: int in standing.keys():
		if stands.has(e):
			continue
		if not jump and not f["did"] in RaidBoardRams.LIFTED and (before.get("units", []) as Array).any(func(u: Dictionary) -> bool: return int(u["smash"]) == e):
			_due[e] = ram_after  # it stands until the last blow lands
			for u: Dictionary in before["units"]:
				if int(u["smash"]) == e:
					var way := _model.middle(e)[0] - _model.corners[int(u["corner"])]
					_blows[e] = Vector3(way.x, 0, way.y).normalized()
			continue
		_take(e)
		_due.erase(e)
	if not _due.has(_still):
		_still = -1


## The roadblock of street `e` is gone, and its wreck with it.
func _take(e: int) -> void:
	(standing[e] as Node).queue_free()
	standing.erase(e)
	if _wrecks.has(e):
		(_wrecks[e] as Node).queue_free()
		_wrecks.erase(e)


## Nothing shoves the roadblock of street `e` any more until the next frame.
func hold_still(e: int) -> void:
	_still = e


## Headlamps shine on the roadblock that is about to break, `share` of their light.
func glare(share: float) -> void:
	if standing.has(_still):
		((standing[_still] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"flash", share)


## All that was due has happened: broken roadblocks are gone.
func finish() -> void:
	for e: int in _due.keys():
		_take(e)
	_due.clear()
	_lamp_t = INF
	if _lamp != null:
		_lamp.hide()


## The barricade of street `e`: concrete barriers with what is left of their hazard paint, and lamps on them.
func _barricade(e: int) -> MeshInstance3D:
	var node := _props.model_of(self, "Wall%d" % e, "wall", WALL, look.wall_high)
	node.basis = _props.over_street(e).scaled(Vector3.ONE * look.wall_high * look.metre)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"blink", 1.0)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"stain", look.asphalt.lightened(0.2))
	node.visible = false
	if (_model.data["sites"] as Array).any(func(q: Dictionary) -> bool: return q["kind"] == RaidBoardRams.GARAGE):
		var wreck := _props.model_of(self, "Wreck%d" % e, "wreck", WRECK, look.wall_high)
		(wreck.material_override as ShaderMaterial).set_shader_parameter(&"paint_all", look.works_paint * look.stone)
		(wreck.material_override as ShaderMaterial).set_shader_parameter(&"stain", look.rust)
		(wreck.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.95)
		wreck.visible = false
		_wrecks[e] = wreck
	return node


## Sparks where a bumper strikes steel.
const SPARKS := 34


## What stands in street `e` bursts: slabs, steel, stones and dust.
func _burst(e: int) -> void:
	var way: Vector3 = _blows.get(e, Vector3.ZERO)
	_props.debris.throw(_props.at_street(e), look.chunks, "WALL", way)
	var high := look.wall_high * _props.bulk * look.metre
	var met := _props.at_street(e) - way * high * 0.3  # where the bumper is
	_props.debris.flash(met + way * high * 0.8 + _props.facing.z * high * 1.2 + Vector3.UP * high * 0.4, 0.6, look.impact, _props.facing.z)  # before all that flies
	_props.debris.sparks(met + Vector3.UP * high * 0.3, SPARKS, way)  # on, ahead of what struck it
	_props.debris.dust(_props.at_street(e) + way * high * 0.4, 1.0)  # at its foot, round the bumper
	if _wrecks.has(e):
		_shoved.append({"node": _wrecks[e], "way": way, "from": (_wrecks[e] as Node3D).position, "t": 0.0})
		_wrecks.erase(e)
	if not Settings.reduce_effects:
		_leave_lamp(_props.at_street(e) + way.cross(Vector3.UP) * look.wall_high * _props.bulk * look.metre * 0.9)


## One lamp of it lies at world point `at`.
func _leave_lamp(at: Vector3) -> void:
	if _lamp == null:
		_lamp = MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radial_segments = 6
		ball.rings = 3
		ball.radius = LAMP * look.metre
		ball.height = ball.radius * 2.0
		_lamp.mesh = ball
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = look.lamp * 2.2
		mat.render_priority = RaidBoardProps.ORDER + 2
		_lamp.material_override = mat
		add_child(_lamp)
	_lamp.position = at + Vector3.UP * LAMP * look.metre
	_lamp.hide()
	_lamp_t = 0.0


## Moves them on; `near` = how close the camera is (0 the map, 1 the street).
func advance(delta: float, near: float) -> void:
	_t += delta
	for e: int in _due.keys():
		_due[e] -= delta
		if float(_due[e]) <= 0.0:
			_due.erase(e)
			_burst(e)
			_take(e)
	_lamp_t += delta
	if _lamp != null:
		_lamp.visible = near > 0.5 and BLINKS.any(func(s: float) -> bool: return _lamp_t >= s and _lamp_t < s + BLINK)
	for q in _shoved:
		q["t"] = float(q["t"]) + delta
		var gone := 1.0 - pow(1.0 - clampf(float(q["t"]) / SHOVING, 0.0, 1.0), 2.0)
		var node: Node3D = q["node"]
		node.visible = near > 0.01
		node.position = (q["from"] as Vector3) + ((q["way"] as Vector3) * 0.4 + (q["way"] as Vector3).cross(Vector3.UP)) * WRECK_SHOVED * look.metre * gone
		node.rotation.y += delta * 3.0 * (1.0 - gone)
	for e: int in standing:
		var w: MeshInstance3D = standing[e]
		w.visible = near > 0.01
		w.scale = Vector3.ONE * maxf(0.01, near) * look.wall_high * _props.bulk * look.metre
		w.position = _props.at_street(e)
		if _wrecks.has(e):
			_put_wreck(e, near)
		if _rammed.has(e) and e != _still and not Settings.reduce_motion:
			var beat := fmod(_t, look.ram_seconds)
			var shove := exp(-beat * 9.0)
			w.position += (_rammed[e] as Vector3) * look.ram_shove * look.metre * shove + _props.facing.x * sin(_t * 46.0) * 0.5 * shove
			w.position.y += 2.0 * look.metre * shove
			if beat < delta and near > 0.5:  # a blow: its stones and dust
				_props.debris.throw(_props.at_street(e), RAM_STONES, "RAM")
				_props.debris.dust(_props.at_street(e), 0.1)


## The wreck of street `e` stands behind its roadblock, seen from whoever comes at it.
func _put_wreck(e: int, near: float) -> void:
	var m := _model.middle(e)
	var way: Vector3 = _rammed.get(e, Vector3.ZERO)
	if way == Vector3.ZERO:
		var to := _model.target_at((_model.data["targets"] as Array).size() - 1) - m[0]
		way = Vector3(m[1].x, 0, m[1].y) * (1.0 if to.dot(m[1]) >= 0.0 else -1.0)
	var node: MeshInstance3D = _wrecks[e]
	var high := look.wall_high * _props.bulk * look.metre
	node.visible = near > 0.01
	node.basis = (Basis(Vector3.UP, atan2(way.x, way.z) + WRECK_TURN)).scaled(Vector3.ONE * maxf(0.01, near) * high * WRECK_LONG)
	node.position = _props.at_street(e) + way * high * WRECK_BACK
