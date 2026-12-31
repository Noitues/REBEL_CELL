class_name RoomLock
extends Node3D
## The fight's ring as the lock on a room's back door (group "fight", docs/storyboards/transitions/fight_rest.md): collar, lamp, the two
## leaves that part with half of the ring each. It knows nothing of the fight. Whoever draws the ring asks
## `ring_px()` where it stands and gives the ring's picture as `face`; whoever tells the fight gives it a `LockTake` state (`put`). It hangs in a hall of
## the World (`WorldRoom`, whose child it is) or in a room of the old street; what lies behind its leaves is the room's own store.

const FACE_Z := 0.075  ## the ring's face and the collar's front stand this far off the door (BU)
const COLLAR_Z := 0.09
const LEAF_THICK := 0.05

## The ring's picture (square, the ring filling it), or null.
var face: Texture2D = null:
	set(v):
		face = v
		for m in _faces:
			(m.material_override as ShaderMaterial).set_shader_parameter(&"face", v)
			m.visible = v != null and not on_glass
## The ring is drawn on the glass before the room (`LockGlass`) and not on the door: while the camera stands.
var on_glass := false:
	set(v):
		on_glass = v
		face = face
var room := ""
## It goes with its hall and is never taken off the door (the last room's).
var stays := false
## The last state given to `put`.
var state: Dictionary = {}

var _rig: RouteRig
var _view: StreetRouteView
var _hall: WorldRoom = null  # in the World
var _framed := true
var _aspect := 1.0  # of the picture, where there is no view
var _mat: ShaderMaterial
var _cfg: Dictionary
var _leaves: Array[Node3D] = []
var _faces: Array[MeshInstance3D] = []
var _beat := 0.0
var _own_tint := Palette.NO_TINT  # the room's, while it beats
var _bars: Array[MeshInstance3D] = []
var _wall := Vector2.ZERO  # the back wall's size (BU)
var _mid := Vector3.ZERO  # the ring's middle on the door
var _r := 0.0
var _down := 0.0  # the hall's camera looks a little under the wall's middle: a ring that stands off the wall hangs so much lower (BU)
var _px := 0.0  # BU of a px at `ref_h` when the camera stands
var _energy := 1.0
## What stands along its side walls (`_dress`).
var _beside: MeshInstance3D
var _door_was := 0


## Hangs a lock on room `id` of `view`; `stand` is the passage that will bring the camera (its `ring`, or its `margin` and `deep`). A boss's door has `bars` across it, one for each time it will change.
## In the World the hall is built with it. Null when the room cannot be shown.
## `framed` = false: the fight screen brings its own frame and none is built (`rooms.lock.frame` false says so for every screen).
static func hang(view: StreetRouteView, id: String, stand: Dictionary, bars: int = 0, framed: bool = true) -> RoomLock:
	var lock := RoomLock.new()
	lock.name = "RoomLock"
	lock.room = id
	lock._rig = view.rig
	lock._view = view
	lock._framed = framed
	if view is WorldRouteView:
		lock._hall = (view as WorldRouteView).ground().open_hall(id)
		if lock._hall == null:
			lock.free()
			return null  # this room has no place in the World's street
	lock._build(view, stand, bars)
	return lock


## A lock that was hung in a hall of its own (`hang_in`) is the one of room `id` of `view` from now on: the last room of the climb.
func join(view: StreetRouteView, id: String) -> void:
	room = id
	_rig = view.rig
	_view = view


## Hangs a lock in `hall`, a hall no street view knows (`WorldRoom.alone`), seen in a picture `aspect` wide for its height. With `night` there is no store
## behind the leaves: one looks out. `ring_px` and all that asks for the screen need a view and are not to be asked here.
static func hang_in(hall: WorldRoom, aspect: float, night: bool, framed: bool = true) -> RoomLock:
	var lock := RoomLock.new()
	lock.name = "RoomLock"
	lock._hall = hall
	lock._framed = framed
	lock._aspect = aspect
	lock._build(null, {}, 0)
	lock._mat.set_shader_parameter(&"night_behind", night)
	return lock


## Takes the lock off: the door is the wall's own again.
func take_down() -> void:
	if _hall != null:
		_hall.has_lock = false
	_mat.set_shader_parameter(&"locked", false)
	_mat.set_shader_parameter(&"lime_run", 0.0)
	_mat.set_shader_parameter(&"plate_k", 1.0)
	_mat.set_shader_parameter(&"livery_k", 0.0)
	_mat.set_shader_parameter(&"door", _door_was)
	_mat.set_shader_parameter(&"tint", Palette.NO_TINT)
	_bare(false)
	queue_free()


## Where the ring stands on the screen now: `center`, `radius` (px of the street view's control).
func ring_px() -> Dictionary:
	var c := _screen(_mid + Vector3(0.0, 0.0, FACE_Z))
	return {"center": c, "radius": c.distance_to(_screen(_mid + Vector3(0.0, _r, FACE_Z)))}


## How far each half of the ring has gone (px), and between which x of the screen it can be seen: the side walls hide the rest.
func parted_px() -> Dictionary:
	var c := _screen(_mid + Vector3(0.0, 0.0, FACE_Z))
	return {"by": _screen(_mid + Vector3(_way(), 0.0, FACE_Z)).x - c.x,
		"from": _screen(Vector3(-_wall.x * 0.5, _mid.y, FACE_Z)).x, "to": _screen(Vector3(_wall.x * 0.5, _mid.y, FACE_Z)).x}


## The places of `n` things to take in the open store (px), as large as cards in the hand; two rows from five on.
func loot_px(n: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var look: Array = _cfg["loot_px"]
	var k := _rig.size.y / float(_cfg["ref_h"])
	var card := Vector2(float(look[0]), float(look[1])) * k
	var gap := float(look[2]) * k
	var mid: Vector2 = ring_px()["center"]
	var rows := 1 if n <= 3 else 2
	var per := ceili(float(n) / rows)
	if rows == 2:
		card *= 0.8
	for i in n:
		var row := i / per
		var here := mini(per, n - row * per)
		var x := (float(i - row * per) - float(here - 1) * 0.5) * (card.x + gap)
		var y := (float(row) - float(rows - 1) * 0.5) * (card.y + gap)
		out.append(Rect2(mid + Vector2(x, y) - card * 0.5, card))
	return out


## Shows a `LockTake` state.
func put(s: Dictionary) -> void:
	state = s
	for i in _leaves.size():
		_leaves[i].position.x = (-1.0 if i == 0 else 1.0) * _way()
		_seat(_leaves[i])
	var energy := _energy * float(s["level"])
	var lit := float(StreetRouteConfigData.shipped().rooms["energy_lit"])
	if _rig == null:
		_hall.set_light(energy / lit, 0.0)
	else:
		_rig.set_room_energy(room, energy if _hall == null else energy / lit)  # a hall takes a level
	var ours := float(s["lime"])
	_mat.set_shader_parameter(&"plate_k", 1.0)
	if ours > 0.0 and _view != null:
		# The fight's dimming lies over the finished picture, so the room cannot shine through it: it goes as the room turns ours.
		var ways: Dictionary = StreetRouteConfigData.shipped().passages
		var light := lerpf(float(ways["in_fight"]["still_level"]), float(ways["common"]["won"]["level"]), ours)
		_view.modulate = Color(light, light, light)
		var brighter := light / float(ways["in_fight"]["still_level"]) * float(s["level"]) / float(_cfg["take"]["rest_level"])
		_mat.set_shader_parameter(&"plate_k", 1.0 / brighter)  # the plates stay as dark as in the fight
	if _view != null and _view.passage_pool_now() > 1.0 - ours:
		_view.passage_pool(1.0 - ours)  # nothing dark lies before an open store
	_mat.set_shader_parameter(&"lime_run", float(s["run"]))
	var walked := float(s["lime"]) * float(StreetRouteConfigData.shipped().rooms["walked_k"])
	if _rig == null:
		_hall.set_walked(walked)
	else:
		_rig.set_room_walked(room, walked)
	_mat.set_shader_parameter(&"door_open", _way() / _wall.x)  # after the rig, which has its own door in there
	_mat.set_shader_parameter(&"energy", energy)  # and a hall's most: an open store shines past it
	quiet(1.0 - ours)
	put_light(s)


## While there is a wheel (`k` 1) the things beside it stand back: nothing may pull the eye off it. With no wheel they have all their light.
func quiet(k: float) -> void:
	if _beside != null:
		_beside.set_instance_shader_parameter(&"given", lerpf(1.0, float((_cfg["story"] as Dictionary)["beside_wheel"]), k))


## The way in: the door stands open (0) and shuts with the ring on it (1). Heavy: it tears loose and runs into its stop.
func shut(k: float) -> void:
	state["open"] = 1.0 - k * k * k
	for i in _leaves.size():
		_leaves[i].position.x = (-1.0 if i == 0 else 1.0) * _way()
		_seat(_leaves[i])
	quiet(k)
	_mat.set_shader_parameter(&"door_open", _way() / _wall.x)


## Only the lock's own lights of a state: lamp and seam. The room's light stays whose it is (a passage's, on the way in).
func put_light(s: Dictionary) -> void:
	var red := float(s["red"])
	var lamp := _rgb(_cfg["crack"]).lerp(_rgb(StreetRouteConfigData.shipped().rooms["walked_light"]), float(s["lime"]))
	var crack := _rgb(_cfg["crack"]).lerp(_rgb(_cfg["crack_red"]), red)
	if _hall == null:
		_mat.set_shader_parameter(&"door_lamp", float(s["lamp"]))
		_mat.set_shader_parameter(&"lamp_col", lamp.lerp(_rgb(_cfg["crack_red"]), red * 0.75))
	else:
		# One lamp in a hall: this one, with the hall's own light.
		var tint := RoomMaterial.color_of(_hall.kind, _hall.is_elite()).lerp(_rgb(StreetRouteConfigData.shipped().rooms["walked_light"]), float(s["lime"]))
		_mat.set_shader_parameter(&"lamp_gain", float((_hall.look["lamp_gain_of"] as Dictionary).get(_hall.kind, _hall.look["lamp_gain"])) * float(s["lamp"]))
		_mat.set_shader_parameter(&"lamp_tint", tint.lerp(_rgb(_cfg["crack_red"]), red * 0.75))
	_mat.set_shader_parameter(&"crack", Color(crack.r, crack.g, crack.b, float(s["crack"])))


## The light the room has at rest (the passage's last `set_room_energy`): `put` takes its share of it.
func hold_light() -> void:
	_energy = float(_mat.get_shader_parameter(&"energy"))


## Another light for the room of this lock than every fight's: its colour, and how many times as bright.
func light_room(colour: Color, times: float) -> void:
	_mat.set_shader_parameter(&"tint", colour)
	_energy *= times


## Called in every picture of the way in, after its light: the room's light by `k` (0 to 1) red, and as much stronger (`rooms.lock.beat`: the colour, how many times as bright); 0: its own again.
func beat(k: float) -> void:
	if k <= 0.0 and _beat <= 0.0:
		return
	if _beat <= 0.0:
		_own_tint = _mat.get_shader_parameter(&"tint")
	_beat = k
	var look: Dictionary = _cfg["beat"]
	_mat.set_shader_parameter(&"tint", _own_tint.lerp(_rgb(look["light"]), k))
	_mat.set_shader_parameter(&"energy", float(_mat.get_shader_parameter(&"energy")) * lerpf(1.0, float(look["times"]), k))
	put_light(state.merged({"red": maxf(float(state["red"]), k)}, true))


## How many bars still lie across the door.
func bars_up() -> int:
	return _bars.filter(func(b: MeshInstance3D) -> bool: return b.visible).size()


## Whether `m` is one of the door's bars.
func is_bar(m: MeshInstance3D) -> bool:
	return m in _bars


## `left` bars still hold; the next one is `k` of its way down (0..1), then it is gone.
func set_bars(left: int, k: float = 0.0) -> void:
	for i in _bars.size():
		_bars[i].visible = i < left
		_bars[i].position = Vector3.ZERO
		_bars[i].rotation = Vector3.ZERO
		if i == left - 1 and k > 0.0:
			_bars[i].position = Vector3(0.0, -k * _wall.y, 0.12 * k)
			_bars[i].rotation.z = -0.5 * k
			_bars[i].visible = k < 1.0


func _way() -> float:
	return float(state.get("open", 0.0)) * float((_cfg["take"] as Dictionary)["open"]) * _wall.x


func _screen(local: Vector3) -> Vector2:
	var w := transform * local
	if _hall != null:
		w = _hall.global_transform * w
		return _rig.to_screen([w.x, w.y, w.z])
	return _rig.to_screen([w.x, -w.z, w.y])


func _build(view: StreetRouteView, stand: Dictionary, bars: int) -> void:
	_cfg = StreetRouteConfigData.shipped().rooms["lock"]
	var r: Dictionary = view.data.rooms()[room] if _hall == null else _hall.room()
	var f := StreetRoomKit.frame_of(r)
	var o: Vector2 = Vector2(f["origin"]) + Vector2(f["t"]) * float(f["depth"])
	var s: Vector2 = f["s"]
	var t: Vector2 = f["t"]
	transform = Transform3D(Basis(Vector3(s.x, 0.0, -s.y), Vector3.UP, Vector3(-t.x, 0.0, t.y)), Vector3(o.x, float(f["z0"]), -o.y))
	_wall = Vector2(float(f["width"]), float(f["z1"]) - float(f["z0"]))
	var near := _measure(view, r, f, stand)
	_r = float(_cfg["ring_px"]) * _px * near
	_mid = Vector3(0.0, _wall.y * 0.5 - _down, 0.0)
	_mat = _body().material_override as ShaderMaterial
	_bare(true)
	_mat.set_shader_parameter(&"locked", true)
	_door_was = int(_mat.get_shader_parameter(&"door"))
	_mat.set_shader_parameter(&"tint", Color(float(_cfg["room"][0]), float(_cfg["room"][1]), float(_cfg["room"][2])))  # the corporation's colour, as on its front
	_mat.set_shader_parameter(&"door", 1)  # a rack's roll shutter has no seam to break at
	_mat.set_shader_parameter(&"print_tex", load(String(_cfg["print"])))
	_mat.set_shader_parameter(&"print_size", Vector2(float(_cfg["print_px"][0]), float(_cfg["print_px"][1])) * _px)
	_mat.set_shader_parameter(&"print_mid", _mid.y)
	_mat.set_shader_parameter(&"livery", _rgb(_cfg["livery"]))
	_mat.set_shader_parameter(&"livery_k", float(_cfg["livery_k"]))
	_mat.set_shader_parameter(&"bar_rim", float(_cfg["bar_rim"]))
	_energy = float(_mat.get_shader_parameter(&"energy"))
	if _hall != null:
		_hall.has_lock = true
		_hall.add_child(self)
	else:
		view.rig.view.add_to_layer(&"props", self)
	var colour := _wall_colour()
	for side: float in [-1.0, 1.0]:
		_leaf(side, colour, near)
	_dress(float(f["depth"]) if _hall == null else float(_hall.look["props"]))
	_lamp()
	if bars > 0:
		_bar_door(near, bars)
	_seat(self)
	for leaf in _leaves:
		_seat(leaf)
	state = LockTake.rest(_cfg["take"])
	put_light(state)


## How large a px is when the camera stands (`_px`); returns how much smaller a thing at the ring's face is there than on the wall.
func _measure(view: StreetRouteView, r: Dictionary, f: Dictionary, stand: Dictionary) -> float:
	var at: Dictionary = StreetRouteConfigData.shipped().passages["common"]
	var aspect := view.size.x / maxf(view.size.y, 1.0) if view != null else _aspect
	if _hall != null:
		_px = _wall.x / (float(at["ring"]["wall"]) * aspect * float(_cfg["ref_h"]))
		var off := float(_hall.look["wide"]) / float(at["ring"]["wall"]) * 0.5 / tan(deg_to_rad(float(_hall.look["lens"])) * 0.5)  # how far the camera stands off (BU)
		_down = (0.5 - float(at["ring"]["mid_y"])) * _wall.x / (float(at["ring"]["wall"]) * aspect) * FACE_Z / off
		return 1.0 - FACE_Z / off
	var o: Vector2 = Vector2(f["origin"]) + Vector2(f["t"]) * float(f["depth"])
	var from: NetrunPose = view.rig.pose
	var pose := RoomPath.before_ring(r, from, aspect, float(at["ring"]["wall"]), float(at["ring"]["mid_y"])) if stand.has("ring") \
		else RoomPath.inside(r, from, aspect, float(stand.get("margin", at["margin"])), float(stand.get("deep", at["deep"])))
	# Square to the wall a px at `ref_h` is this much of it: the ring has one size on the screen in every room.
	var a := view.rig.to_screen([o.x, o.y, f["z0"]], pose)
	var b := view.rig.to_screen([o.x, o.y, f["z1"]], pose)
	_px = _wall.y / absf(a.y - b.y) * view.size.y / float(_cfg["ref_h"])
	return 1.0 - FACE_Z / pose.dist


func _bare(on: bool) -> void:
	if _rig == null:
		_hall.set_bare(on)
	else:
		_rig.set_room_bare(room, on)


## The room's own mesh.
func _body() -> MeshInstance3D:
	return _hall.hall if _hall != null else _rig.room_mesh(room)


## Tells the meshes of `n` where they stand in the hall.
func _seat(n: Node3D) -> void:
	for m in n.get_children():
		if m is MeshInstance3D and (m as MeshInstance3D).material_override == _mat:
			(m as MeshInstance3D).set_instance_shader_parameter(&"seat", position + (n.position if n != self else Vector3.ZERO))
		elif m is MeshInstance3D and (m as MeshInstance3D) in _faces:
			(m as MeshInstance3D).set_instance_shader_parameter(&"seat", position + n.position + (m as MeshInstance3D).position)


## The back wall's own colour at the floor (as `StreetRoomKit.build_mesh` has it), read from its mesh.
func _wall_colour() -> Color:
	var arrays := (_body().mesh as ArrayMesh).surface_get_arrays(0)
	return (arrays[Mesh.ARRAY_COLOR] as PackedColorArray)[0]


func _leaf(side: float, wall: Color, near: float) -> void:
	var leaf := Node3D.new()
	leaf.name = "LeafLeft" if side < 0.0 else "LeafRight"
	add_child(leaf)
	_leaves.append(leaf)
	var kit := LockKit.new()
	var x0 := minf(0.0, side * LockKit.DOOR_HALF * _wall.x)
	var x1 := maxf(0.0, side * LockKit.DOOR_HALF * _wall.x)
	var h := LockKit.DOOR_TALL * _wall.y
	var z := -0.01
	var top := wall.lerp(wall * 0.55, LockKit.DOOR_TALL)
	kit.quad(PackedVector3Array([Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, h, z), Vector3(x0, h, z)]), [wall, wall, top, top],
		StreetRoomKit.Surface.WALL, LockKit.LEAF, Vector2(x0 + _wall.x * 0.5, 0.0), _wall)
	var steel := _rgb(_cfg["steel"])
	kit.box(Vector3(side * 0.012, h * 0.5, z - LEAF_THICK * 0.5), Vector3(0.024, h, LEAF_THICK), steel * 0.8)
	# The lock: a dark plate for the ring to lie on, and its frame.
	var ink := Palette.INK.srgb_to_linear()
	var collar := float(_cfg["collar_px"]) * _px * near
	kit.half_ring(_mid, side, 0.0, _r * 1.01, FACE_Z - 0.02, ink, false)
	if _framed and bool(_cfg["frame"]):
		_frame(kit, side, collar)
	_mesh(kit, leaf)
	var m := MeshInstance3D.new()
	m.mesh = _half_face(side)
	m.position = _mid + Vector3(0.0, 0.0, FACE_Z)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/city/lock_face.gdshader")
	mat.set_shader_parameter(&"gain", float(_cfg["face_gain"]))
	m.material_override = mat
	m.visible = false
	leaf.add_child(m)
	_faces.append(m)
	if _hall != null:
		for one: StringName in [&"window_mid", &"window_half", &"window_oval"]:
			var is_now: Variant = _mat.get_shader_parameter(one)
			if is_now != null:
				mat.set_shader_parameter(one, is_now)


## The ring's frame: thin steel with small bolts and four lugs. `rooms.lock.frame` false leaves it to a fight screen that brings its own.
func _frame(kit: LockKit, side: float, collar: float) -> void:
	var ink := Palette.INK.srgb_to_linear()
	var steel := _rgb(_cfg["steel"])
	for y: float in [-1.0, 1.0]:
		var lug := _mid + Vector3(side, y, 0.0) * collar * 0.73
		kit.box(lug + Vector3(0.0, 0.0, 0.03), Vector3(0.18, 0.18, 0.06), steel * 0.7)
		kit.box(lug + Vector3(side * 0.045, y * 0.045, 0.07), Vector3(0.04, 0.04, 0.03), steel * 1.5)
	kit.half_ring(_mid + Vector3(0.0, -0.05, 0.0), side, _r, collar * 1.03, 0.012, ink, false)
	kit.half_ring(_mid, side, _r, collar, COLLAR_Z, steel, true)
	kit.half_ring(_mid, side, collar - (collar - _r) * 0.18, collar, COLLAR_Z + 0.004, ink, false)
	for i in 12:
		var a := PI * 0.5 - side * PI * (float(i) + 0.5) / 12.0
		var at := _mid + Vector3(cos(a), sin(a), 0.0) * (_r + collar) * 0.5 + Vector3(0.0, 0.0, COLLAR_Z + 0.012)
		kit.box(at, Vector3(0.024, 0.024, 0.02), steel * 1.4)


## Half of the ring's square picture.
func _half_face(side: float) -> ArrayMesh:
	var x0 := minf(0.0, side * _r)
	var x1 := maxf(0.0, side * _r)
	var u0 := 0.0 if side < 0.0 else 0.5
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(x0, -_r, 0), Vector3(x1, -_r, 0), Vector3(x1, _r, 0), Vector3(x0, -_r, 0), Vector3(x1, _r, 0), Vector3(x0, _r, 0)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(u0, 1), Vector2(u0 + 0.5, 1), Vector2(u0 + 0.5, 0), Vector2(u0, 1), Vector2(u0 + 0.5, 0), Vector2(u0, 0)])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


## The things along its side walls, out of the way of the door: what was done here (`RoomStory`), and a duct under the ceiling.
func _dress(depth: float) -> void:
	var kit := LockKit.new()
	var prop := _rgb(StreetRouteConfigData.shipped().rooms["prop"])
	var solid := StreetRoomKit.Surface.PROP
	var is_node: Dictionary = _view.data.rooms().get(room, {}) if _view != null else {}
	RoomStory.lay(kit, _hall.kind if _hall != null else String(is_node.get("kind", "")), _hall.is_elite() if _hall != null else bool(is_node.get("elite", false)), _wall, depth, prop, int(is_node.get("layer", 1)) - 1)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * _wall.x * 0.44, _wall.y * 0.90, depth * 0.5), Vector3(_wall.x * 0.07, _wall.y * 0.07, depth), prop, solid)
	_beside = _mesh(kit, self)


## The lamp over the door: a hood with a hot tube under it, hung on two rods just over the ring, so that the fight has it in the picture.
func _lamp() -> void:
	var kit := LockKit.new()
	var steel := _rgb(_cfg["steel"])
	var wide := float(_cfg["lamp_px"][0]) * _px
	var y := _mid.y + float(_cfg["lamp_px"][1]) * _px
	kit.box(Vector3(0.0, y + 0.03, 0.22), Vector3(wide * 1.12, 0.05, 0.16), steel * 0.6)
	kit.box(Vector3(0.0, y - 0.012, 0.23), Vector3(wide, 0.030, 0.08), _rgb(_cfg["crack"]) * 1.4, StreetRoomKit.Surface.LIT)
	for x: float in [-0.4, 0.4]:
		kit.box(Vector3(x * wide, (y + _wall.y) * 0.5, 0.22), Vector3(0.02, _wall.y - y, 0.02), steel * 0.5)
	_mat.set_shader_parameter(&"lamp_y", y)
	if _hall != null:
		_mat.set_shader_parameter(&"lamp_rest", float(_cfg["hall_rest"]))
		_mat.set_shader_parameter(&"lamp_at", position + Vector3(0.0, y, 0.0))
	_mesh(kit, self)


## A boss's door: bars across it, above and below the ring's middle.
func _bar_door(near: float, bars: int) -> void:
	var steel := _rgb(_cfg["steel"])
	var collar := float(_cfg["collar_px"]) * _px * near
	for i in bars:
		var kit := LockKit.new()
		var y := _mid.y + (1.0 if i % 2 == 0 else -1.0) * (0.86 - 0.3 * floorf(i / 2.0)) * collar
		kit.box(Vector3(0.0, y, 0.15), Vector3(_wall.x * 0.96, 0.15, 0.10), steel * 0.95, LockKit.STEEL, LockKit.BAR)
		for x in range(-4, 5):
			kit.box(Vector3(float(x) * _wall.x * 0.115, y, 0.21), Vector3(0.05, 0.05, 0.02), steel * 1.5)
		for x: float in [-0.44, 0.44]:
			kit.box(Vector3(x * _wall.x, y, 0.12), Vector3(0.14, 0.26, 0.24), steel * 0.6)
		_bars.append(_mesh(kit, self))


func _mesh(kit: LockKit, to: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.commit()
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m


static func _rgb(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]))
