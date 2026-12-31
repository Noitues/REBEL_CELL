class_name HelixRouteRig
extends WorldRouteRig
## `WorldRouteRig` on THE GENOME CORE: the rooms are halls behind the windows of its two strands, all of them there from the start. A hall is seen through its
## window only, and only from its own side; what the Core has at that place makes room for it. View only.

## Points of the line round an oval window.
const OUTLINE := 40

## Node id -> its hall (every room but the crown).
var halls: Dictionary[String, WorldRoom] = {}
## The run begins before the gate: the street that runs at it is in the picture and has to stand first.
var on_street := false
var _square: HelixSquare
var _glow: HelixGlow = null
var _pane: MeshInstance3D = null
var _signs: Array[HelixSign] = []
var _offered: Array = []
var _seen: Array[String] = []
var _bloom_now := INF  # metres above the ground
var _bloom_goal := 0.0
var _bloom_rate := 0.0


func climb() -> HelixRouteData:
	return data as HelixRouteData


func _process(delta: float) -> void:
	if not _built and world.is_open() and (not on_street or world.has_street(CityViewModel.THEIRS)):
		_built = true
		_raise()
		prepared.emit()
	super(delta)
	if _built:
		_open_seen()
	if is_finite(_bloom_now) and _bloom_now != _bloom_goal:
		_bloom_now = move_toward(_bloom_now, _bloom_goal, minf(delta, LONGEST_FRAME) * _bloom_rate)
		_lay_bloom()


func _raise() -> void:
	var lamp: Dictionary = HelixRouteData.helix()["lamp"]
	world.core.set_glass(1.0, float(lamp["houses"]), float(lamp["far"]))
	world.set_glow(1.0, float(lamp["bloom"]), float(lamp["from"]))
	var metre := world.look.metre
	_glow = HelixGlow.new(world.core, metre)
	world.add_place(_glow)
	_square = HelixSquare.new(world.core, metre)
	world.add_place(_square)
	_hang_signs()
	_close_crown()
	for id: String in room_ids():
		var r: Dictionary = data.rooms()[id]
		if climb().is_crown(id):
			continue
		var look: Dictionary = StreetRouteConfigData.shipped().passages["common"]["hall"]
		var half: Vector2 = r["half"]
		var bu := maxf(half.x * 2.0 * float(HelixRouteData.helix()["hall"]) / float(look["wide"]), 0.01)  # metres of the hall's BU
		var hall_of := WorldRoom.at_window(half * 2.0 / bu, r["oval"], r["kind"], r["elite"], data.corp_id)
		hall_of.set_tanks(RoomMaterial.rgb(HelixRouteData.helix()["tanks"]))
		var w: Transform3D = r["window"]
		hall_of.transform = Transform3D(w.basis * bu * metre, w.origin * metre)
		world.add_place(hall_of)
		halls[id] = hall_of
	_open_seen()
	for id: String in _light:
		_show_room(id)


## Whether a bridge of the run stands between the eye and `p` (world units).
func behind_bridge(p: Vector3) -> bool:
	var eye := world.camera.transform().origin
	var metre := world.look.metre
	var core := climb().core
	var tall := float(HelixRouteData.helix()["bridge_high"]) * metre
	for floor in climb().bridges():
		var a := core.strand(floor, 0) * metre
		var b := core.strand(floor, 1) * metre
		var along := (b - a).normalized()
		var hit: Variant = Plane(along.cross(Vector3.UP), a).intersects_segment(eye, p)
		if hit == null or (hit as Vector3).distance_to(p) < metre:
			continue
		var on := (hit as Vector3) - a
		if on.y > 0.0 and on.y < tall and on.dot(along) > 0.0 and on.dot(along) < a.distance_to(b):
			return true
	return false


## Glass behind the column of light, where the crown is open from front to back.
func _close_crown() -> void:
	for id in room_ids():
		if climb().is_crown(id):
			var r: Dictionary = data.rooms()[id]
			var w: Transform3D = r["window"]
			var metre := world.look.metre
			_pane = world.core.pane((r["half"] as Vector2) * 2.0)
			_pane.transform = Transform3D(w.basis, (w.origin - w.basis.z * float(HelixRouteData.helix()["pane"])) * metre)
			world.add_place(_pane)


## Solace's name in light, on both strands wherever the look tells it (`sign.at`: the floor, metres over its windows).
func _hang_signs() -> void:
	for spot: Array in HelixRouteData.helix()["sign"]["at"]:
		for tube in 2:
			var sign := HelixSign.beside(climb().core.window(float(spot[0]), tube), -1.0 if tube == 0 else 1.0, float(spot[1]), world.look.metre)
			world.add_place(sign)
			_signs.append(sign)


## The halls whose windows look at the eye stand open, the others are the Core's own.
func _open_seen() -> void:
	var eye := world.camera.transform().origin
	_glow.look_from(eye)
	for s in _signs:
		s.set_lit(world.core.power_at(s.position.y / world.look.metre))
	var now: Array[String] = []
	for id: String in halls:
		var h := halls[id]
		h.visible = (eye - h.global_position).dot(h.global_basis.z) > 0.0 or id == _hall_id
		if h.visible:
			now.append(id)
	if now == _seen:
		return
	_seen = now
	var windows: Array[Transform3D] = []
	var sizes := PackedVector3Array()
	var ovals: Array[bool] = []
	for id in _seen:
		var r: Dictionary = data.rooms()[id]
		windows.append(r["window"])
		sizes.append(Vector3(r["half"].x, r["half"].y, float(HelixRouteData.helix()["deep"])))
		ovals.append(r["oval"])
	world.core.open_rooms(windows, sizes, ovals)


func _exit_tree() -> void:
	close_hall()
	if not _left:
		_put_out(world, halls.values(), _signs, [_glow, _square], _pane)
	halls.clear()
	_signs.clear()


var _left := false
## The haze of the climb's lamps goes over so many seconds when the camera leaves for the city.
const GLOW_GOES := 1.2


## The Core keeps the lights of the climb while the camera leaves; the answer puts them out.
func leave_standing() -> Callable:
	_left = true
	var lamp: Dictionary = HelixRouteData.helix()["lamp"]
	if Motion.animating():
		world.create_tween().tween_method(func(k: float) -> void: world.set_glow(k, float(lamp["bloom"]), float(lamp["from"])), 1.0, 0.0, GLOW_GOES)
	else:
		world.set_glow(0.0, 0.0, 1.0)
	return _put_out.bind(world, halls.values(), _signs.duplicate(), [_glow, _square], _pane)


static func _put_out(at: World, rooms: Array, signs: Array, lights: Array, pane: MeshInstance3D) -> void:
	for n: Variant in rooms + signs + lights:
		if is_instance_valid(n):
			(n as Node).queue_free()
	if not is_instance_valid(at):
		return
	if is_instance_valid(at.core):
		if is_instance_valid(pane):
			at.core.drop_pane(pane)
		at.core.open_rooms([], PackedVector3Array(), [])
		at.core.set_bloom(0.0, 1.0, 0.0)
		at.core.set_glass(0.0)
	at.set_glow(0.0, 0.0, 1.0)


func open_hall(id: String) -> WorldRoom:
	close_hall()
	hall = halls.get(id)
	if hall != null:
		_hall_id = id
		_show_room(id)
	return hall


## The camera is out of it again: the hall stays where it is.
func close_hall() -> void:
	var was := _hall_id
	hall = null
	_hall_id = ""
	if halls.has(was):
		halls[was].set_bare(false)
		_show_room(was)


## The rooms one can choose now: they shine, all the others stand back.
func offer(ids: Array) -> void:
	_offered = ids.duplicate()
	for id in halls:
		_show_room(id)


func _show_room(id: String) -> void:
	if not halls.has(id):
		return
	var lit := float(_light.get(id, 0.0)) / float(StreetRouteConfigData.shipped().rooms["energy_lit"])
	halls[id].set_light(lit, _drain if id == _hall_id else 0.0)
	halls[id].set_shine(1.0 if id == _hall_id else _shine_of(id))
	halls[id].set_walked(room_walked_of(id))
	halls[id].set_door(room_door_of(id))


## How much brighter than in a street a room is from out here; one with a lit view behind it (the shop's) has light enough of its own.
func _shine_of(id: String) -> float:
	var on := HelixRouteData.helix()
	var k := float(on["offered"] if id in _offered else on["shine"])
	return k * float(on["view"]) if halls[id].alley != null else k


func set_room_bare(id: String, bare: bool) -> void:
	if halls.has(id):
		halls[id].set_bare(bare)


## An oval window's own line.
func room_outline_px(id: String) -> PackedVector2Array:
	var r: Dictionary = data.rooms().get(id, {})
	if not r.get("oval", false):
		return super(id)
	var out := PackedVector2Array()
	var w: Transform3D = r["window"]
	var half: Vector2 = r["half"]
	for i in OUTLINE:
		var a := TAU * i / OUTLINE
		var p := w * Vector3(cos(a) * half.x, sin(a) * half.y, 0.0) * world.look.metre
		var s := to_screen([p.x, p.y, p.z])
		if not s.is_finite():
			return PackedVector2Array()
		out.append(s)
	return out


func show_bloom(layers: float, band: int, strength: float) -> void:
	_bloom_told = [layers, band, strength]
	_bloom_goal = climb().height_of(layers)
	if _instant() or not is_finite(_bloom_now):
		_bloom_now = _bloom_goal
	_bloom_rate = absf(_bloom_goal - _bloom_now) / float(_bloom_look()["creep_s"])
	_lay_bloom()


static func _bloom_look() -> Dictionary:
	return StreetRouteConfigData.shipped().world["bloom"]


func _lay_bloom() -> void:
	var glow: Array = _bloom_look()["glow"]
	climb().core.set_bloom(_bloom_now, float(HelixRouteData.helix()["bloom"]["full"]), float(_bloom_told[2]) * float(glow[clampi(int(_bloom_told[1]), 0, glow.size() - 1)]))
