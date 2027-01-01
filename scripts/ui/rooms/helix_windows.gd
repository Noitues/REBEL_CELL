class_name HelixWindows
extends Node
## What a run's things in THE GENOME CORE owe the eye: the halls whose windows look at it stand open, the others are the Core's own. The run's rig asks for
## it while it stands; left in the World (`stay`) it goes on by itself, for a camera that still looks at the Core. View only.

var world: World
## Node id -> its hall.
var halls: Dictionary[String, WorldRoom] = {}
var glow: HelixGlow = null
var square: HelixSquare = null
var signs: Array[HelixSign] = []
var _rooms: Dictionary
var _seen: Array[String] = []


## `rooms`: the run's rooms (`StreetRouteData.rooms`).
func _init(p_world: World, rooms: Dictionary) -> void:
	name = "HelixWindows"
	world = p_world
	_rooms = rooms
	set_process(false)


## From now on it looks for itself; it belongs to the World.
func stay() -> void:
	world.add_child(self)
	set_process(true)


func _process(_delta: float) -> void:
	look("")


## `inside`: the hall the camera is in, or "".
func look(inside: String) -> void:
	var eye := world.camera.transform().origin
	glow.look_from(eye)
	for s in signs:
		s.set_lit(world.core.power_at(s.position.y / world.look.metre))
	var now: Array[String] = []
	for id: String in halls:
		if (eye - halls[id].global_position).dot(halls[id].global_basis.z) > 0.0 or id == inside:
			now.append(id)
	if now.size() > GenomeCore.MOST_ROOMS:  # the Core opens no more: the nearest
		now = _nearest(now, eye)
	for id: String in halls:
		halls[id].visible = id in now
		halls[id].see_from(eye, id == inside)
	if now == _seen:
		return
	_seen = now
	var windows: Array[Transform3D] = []
	var sizes := PackedVector3Array()
	var ovals: Array[bool] = []
	for id in _seen:
		var r: Dictionary = _rooms[id]
		windows.append(r["window"])
		sizes.append(Vector3(r["half"].x, r["half"].y, float(HelixRouteData.helix()["deep"])))
		ovals.append(r["oval"])
	world.core.open_rooms(windows, sizes, ovals)


## As many of `ids` as the Core opens, in their order.
func _nearest(ids: Array[String], eye: Vector3) -> Array[String]:
	var near := ids.duplicate()
	near.sort_custom(func(a: String, b: String) -> bool:
		var x := eye.distance_squared_to(halls[a].global_position)
		var y := eye.distance_squared_to(halls[b].global_position)
		return x < y if x != y else a < b)
	near.resize(GenomeCore.MOST_ROOMS)
	return ids.filter(func(id: String) -> bool: return id in near)


## All of it leaves the Core.
func clear() -> void:
	for node: Variant in halls.values() + signs + [glow, square]:
		if is_instance_valid(node):
			(node as Node).queue_free()
	halls.clear()
	signs.clear()
	queue_free()
