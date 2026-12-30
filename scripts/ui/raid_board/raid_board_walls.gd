class_name RaidBoardWalls
extends Node3D
## The roadblocks as barricades in the street: they come and go with the frame, are shoved by each blow of a ram and burst at the last one.
## View only; RaidBoardProps says where a street is and how a thing lies across it.

const WALL := preload("res://assets/raid/props/roadblock.glb")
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


func _init(p_look: RaidBoardLookData, p_props: RaidBoardProps) -> void:
	look = p_look
	_props = p_props
	name = "Walls"


func open(p_model: RaidBoardModel) -> void:
	_model = p_model
	for c in get_children():
		c.queue_free()
	for d: Dictionary in [standing, _rammed, _due]:
		d.clear()


## The roadblocks of frame `f`, that came after `before`: new ones stand, those a ram has broken wait for its last blow.
func show_frame(f: Dictionary, before: Dictionary, jump: bool) -> void:
	var stands := {}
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
		if not jump and (before.get("units", []) as Array).any(func(u: Dictionary) -> bool: return int(u["smash"]) == e):
			_due[e] = look.ram_charge  # it stands until the last blow lands
			for u: Dictionary in before["units"]:
				if int(u["smash"]) == e:
					var way := _model.middle(e)[0] - _model.corners[int(u["corner"])]
					_blows[e] = Vector3(way.x, 0, way.y).normalized()
			continue
		(standing[e] as Node).queue_free()
		standing.erase(e)
		_due.erase(e)


## The barricade of street `e`: concrete barriers with what is left of their hazard paint, and lamps on them.
func _barricade(e: int) -> MeshInstance3D:
	var node := _props.model_of(self, "Wall%d" % e, "wall", WALL, look.wall_high)
	node.basis = _props.over_street(e).scaled(Vector3.ONE * look.wall_high * look.metre)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"blink", 1.0)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"stain", look.asphalt.lightened(0.2))
	node.visible = false
	return node


## What stands in street `e` bursts: slabs, steel, stones and dust.
func _burst(e: int) -> void:
	var way: Vector3 = _blows.get(e, Vector3.ZERO)
	_props.debris.throw(_props.at_street(e), look.chunks, "WALL", way)
	_props.debris.flash(_props.at_street(e), 0.6)
	_props.debris.sparks(_props.at_street(e) - way * look.wall_high * _props.bulk * look.metre * 0.3, 16, way)
	_props.debris.dust(_props.at_street(e) + way * look.wall_high * _props.bulk * look.metre, 1.0)


## Moves them on; `near` = how close the camera is (0 the map, 1 the street).
func advance(delta: float, near: float) -> void:
	_t += delta
	for e: int in _due.keys():
		_due[e] -= delta
		if float(_due[e]) <= 0.0:
			_due.erase(e)
			_burst(e)
			(standing[e] as Node).queue_free()
			standing.erase(e)
	for e: int in standing:
		var w: MeshInstance3D = standing[e]
		w.visible = near > 0.01
		w.scale = Vector3.ONE * maxf(0.01, near) * look.wall_high * _props.bulk * look.metre
		w.position = _props.at_street(e)
		if _rammed.has(e) and not Settings.reduce_motion:
			var beat := fmod(_t, look.ram_seconds)
			var shove := exp(-beat * 9.0)
			w.position += (_rammed[e] as Vector3) * look.ram_shove * look.metre * shove + _props.facing.x * sin(_t * 46.0) * 0.5 * shove
			w.position.y += 2.0 * look.metre * shove
			if beat < delta and near > 0.5:  # a blow: its stones and dust
				_props.debris.throw(_props.at_street(e), RAM_STONES, "RAM")
				_props.debris.dust(_props.at_street(e), 0.1)
