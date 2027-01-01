class_name WorldRouteRig
extends RouteRig
## `RouteRig` on the `World`: the picture is the World's, the camera is the World's one camera, a room is a lit bay of its street until the camera goes there;
## then the hall behind that bay is built (`WorldRoom`), and it stands until the camera is back in the street. View only.

## The frame of a board over the road, as a share of its shorter side.
const FRAME := 0.24

var world: World = null
## The hall the camera goes to, is in, or comes from (null in the street).
var hall: WorldRoom = null
var _hall_id := ""
## Seconds a frame counts for a shutter at most: the frame that raised the street is a long one, and they are seen coming down after it.
const LONGEST_FRAME := 0.1
var _walked: Dictionary = {}
## Before the rooms the run cannot go to now (null until the street stands).
var shutters: WorldShutters = null
## What THE BLOOM has overgrown (null until the street stands), and what it was told before: [layers, band, strength].
var bloom: WorldBloom = null
## The cars and holo signs over the city behind the street (null until the street stands).
var sky: RunSky = null
var _bloom_told: Array = [0.0, 0, 0.0]
var _light: Dictionary = {}


## `model` is not used: there is one city.
func setup(p_data: StreetRouteData, _model: CityModel) -> void:
	data = p_data
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world = World.of_session()
	world.lend(self)
	_grade = ShaderMaterial.new()
	_grade.shader = load("res://shaders/city/route_grade.gdshader")
	_tex = TextureRect.new()
	_tex.name = "WorldPicture"
	_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.texture = world.texture
	_tex.material = _grade
	add_child(_tex)
	pose = NetrunPose.new()  # the old camera's; nothing here is seen from it
	set_process(true)


func _process(delta: float) -> void:
	if not _built and world.has_street(route().site, route().stretch):
		_built = true
		var kinds := {}
		for r: Dictionary in data.rooms().values():
			kinds[r["bay"]] = r["kind"]
		shutters = WorldShutters.new(world.street, kinds)
		bloom = WorldBloom.new(route(), world.street)
		bloom.show(_bloom_told[0], _bloom_told[1], _bloom_told[2])
		sky = RunSky.new(world.street.plan, world.look.metre)
		world.street.fronts.root.add_child(sky)
		world.show_from(world.shown())  # the shutters take the World's numbers too
		for id: String in _light:
			_show_room(id)
		shutters.roll(0.0, _instant())
		prepared.emit()
	if shutters != null:
		shutters.roll(minf(delta, LONGEST_FRAME), _instant())
		bloom.creep(minf(delta, LONGEST_FRAME), _instant())
		var fronts: WorldStreetBuilder = world.street.fronts if world.street != null else null
		var back := float(asks)
		if fronts != null and fronts.over() != over:
			fronts.stand_over(over)
			sky.show_at(over)
			world.step_back(over)  # all but our street steps back in the overview
		if fronts != null and fronts.offered() != offered:
			fronts.offer(offered)
		if fronts != null and fronts.back() != back:
			fronts.windows_back(back if _instant() else move_toward(fronts.back(), back, minf(delta, LONGEST_FRAME) / world.numbers.window_back_seconds))
	if moving():
		_gone += delta / _lasts
		if _gone >= 1.0:
			stand_at(_goal)
		else:
			world.show_from(_start.mix(_goal, NetrunCameraRig.ease(_gone)))
			pose_changed.emit()


func _exit_tree() -> void:
	close_hall()
	if shutters != null:
		shutters.clear()
		bloom.clear()
	if is_instance_valid(sky):
		sky.queue_free()


## THE BLOOM's front stands at `layers` of the run in `band`; `strength` 0: there is none.
func show_bloom(layers: float, band: int, strength: float) -> void:
	_bloom_told = [layers, band, strength]
	if bloom != null:
		bloom.show(layers, band, strength)


## The data as what it is.
func route() -> WorldRouteData:
	return data as WorldRouteData


## The boards that hang over the road before the wall, as outlines on the screen: the paths on the wall go on behind them.
func boards_px() -> Array[PackedVector2Array]:
	return [] as Array[PackedVector2Array] if world.street == null or not world.street.is_done() else _outlines(world.street.fronts.boards_at())


## The lit signs on the walls, as outlines on the screen: no word of ours has to lie on one.
func signs_px() -> Array[PackedVector2Array]:
	return [] as Array[PackedVector2Array] if world.street == null or not world.street.is_done() else _outlines(world.street.fronts.signs_at())


func _outlines(boards: Array[PackedVector3Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for corners in boards:
		var area := PackedVector2Array()
		for c in corners:
			area.append(_px(c))
		area = _framed(area)
		if not Array(area).any(func(p: Vector2) -> bool: return not p.is_finite()):
			out.append(area)
	return out


## A board with the frame round it.
static func _framed(area: PackedVector2Array) -> PackedVector2Array:
	if area.size() < 3 or Array(area).any(func(p: Vector2) -> bool: return not p.is_finite()):
		return area
	var wide := Rect2(area[0], Vector2.ZERO)
	for p in area:
		wide = wide.expand(p)
	var mid := wide.get_center()
	var out := PackedVector2Array()
	for p in area:
		out.append(p + (p - mid).sign() * minf(wide.size.x, wide.size.y) * FRAME)
	return out


# --- Camera -----------------------------------------------------------------------------------

## The camera stands at `p` now.
func stand_at(p: WorldPose) -> void:
	_goal = null
	world.show_from(p)
	pose_changed.emit()


## The camera goes to `p` in `seconds`; at once headless and with effects reduced. No press ends it and it eats none: the number keys work while it leans
## (that is why it is no `CameraRun`).
func go_to(p: WorldPose, seconds: float) -> void:
	if _instant() or seconds <= 0.0 or not _built:
		stand_at(p)
		return
	_start = world.shown()
	_goal = p
	_gone = 0.0
	_lasts = seconds


var _start: WorldPose = null
var _goal: WorldPose = null
var _gone := 0.0
var _lasts := 1.0


func moving() -> bool:
	return _goal != null


func complete_move() -> void:
	if moving():
		stand_at(_goal)


# --- Rooms ------------------------------------------------------------------------------------

## Builds the hall of node `id` behind its bay.
func open_hall(id: String) -> WorldRoom:
	if _hall_id == id and is_instance_valid(hall):
		return hall
	close_hall()
	var r: Dictionary = data.rooms()[id]
	hall = WorldRoom.behind(world.street, r["bay"], r["kind"], r["elite"], data.corp_id, RoomWhat.of_room(r))
	if hall != null:
		_hall_id = id
		hall.open_in(world)
		_show_room(id)
	return hall


## What this page hung in the street stays when the page goes, for a camera that still looks at it: the hall, the shutters, the Bloom. The caller calls
## what it gets here once nobody sees the street any more.
func leave_standing() -> Callable:
	var kept := [hall, shutters, bloom, world.street, sky]
	sky = null
	hall = null
	_hall_id = ""
	shutters = null
	bloom = null
	return _take_down.bind(kept)


static func _take_down(kept: Array) -> void:
	if is_instance_valid(kept[0]):
		(kept[0] as WorldRoom).leave()
	if kept[1] != null:
		(kept[1] as WorldShutters).clear()
	if kept[2] != null and is_instance_valid(kept[3]):
		(kept[2] as WorldBloom).clear()
	if is_instance_valid(kept[4]):
		(kept[4] as RunSky).queue_free()


## The hall goes; its bay is on the front again.
func close_hall() -> void:
	if is_instance_valid(hall):
		hall.leave()
	hall = null
	_hall_id = ""


func room_ids() -> Array:
	var out: Array = data.rooms().keys()
	IdSort.sort_ids(out)
	return out


func set_room_energy(id: String, energy: float) -> void:
	_light[id] = energy
	_show_room(id)


func set_room_walked(id: String, k: float) -> void:
	_walked[id] = k
	_show_room(id)


func room_walked_of(id: String) -> float:
	return float(_walked.get(id, 0.0))


func set_room_door(id: String, k: float) -> void:
	_doors[id] = k
	if id == _hall_id and is_instance_valid(hall):
		hall.set_door(k)


func room_door_of(id: String) -> float:
	return float(_doors.get(id, 0.0))


func set_room_drain(id: String, k: float) -> void:
	_drain = k
	_show_room(id)


## A choice is open: the street's ordinary windows stand back behind the rooms.
var asks := false
## The bays of the rooms of that choice, in the order of their ids.
var offered: Array[String] = []:
	set(value):
		offered = value.duplicate()
		IdSort.sort_ids(offered)
## How far the whole run is in the picture (0 to 1): what is no room of it steps further back.
var over := 0.0
## The rooms whose shutters stand open although nobody can go there yet, because the whole run is looked at.
var shown_too: Array[String] = []:
	set(value):
		if value == shown_too:
			return
		var changed := shown_too + value
		shown_too = value
		for id in changed:
			_show_room(id)
var _doors: Dictionary = {}
var _drain := 0.0
## How far the camera is inside its hall: a won room stands in our lime for who is in it; from the street only its frame says that it is ours.
var inside := 1.0


func _show_room(id: String) -> void:
	var lit := float(_light.get(id, 0.0)) / float(StreetRouteConfigData.shipped().rooms["energy_lit"])
	if id == _hall_id and is_instance_valid(hall):
		hall.set_light(lit, _drain)
		hall.set_walked(room_walked_of(id) * inside)
		hall.set_door(room_door_of(id))
	if _built and shutters != null:  # null: the street stands on for somebody else (`leave_standing`)
		var too: bool = id in shown_too and not data.rooms()[id]["bay"] in offered  # what can be chosen keeps its light, all later rooms the same less
		world.street.fronts.choose(data.rooms()[id]["bay"], float(StreetRouteConfigData.shipped().world["overview_rooms"]) if too else clampf(lit, 0.0, 1.0))
		shutters.open(data.rooms()[id]["bay"], id in shown_too or lit >= 1.0 or room_walked_of(id) > 0.0 or id == _hall_id)
		world.street.fronts.make_ours(data.rooms()[id]["bay"], room_walked_of(id))


func set_room_bare(id: String, bare: bool) -> void:
	if id == _hall_id and is_instance_valid(hall):
		hall.set_bare(bare)


func room_mesh(_id: String) -> MeshInstance3D:
	return null


# --- Projection: a point is a world point [x, y, z] ----------------------------------------------

func to_screen(p: Array, _at: NetrunPose = null) -> Vector2:
	return _px(Vector3(p[0], p[1], p[2]))


func _px(p: Vector3) -> Vector2:
	return world.camera.project(p) * size / world.camera.viewport


func room_corners_px(id: String, _at: NetrunPose = null) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector3 in (data.rooms().get(id, {}) as Dictionary).get("corners", PackedVector3Array()):
		var s := _px(p)
		if not s.is_finite():
			return PackedVector2Array()
		out.append(s)
	return out


# --- What only the old city has -------------------------------------------------------------------

func set_near_cut(_depth: float) -> void:
	pass


func keep_clear(_id: String) -> void:
	pass


func set_occlusion(_rec: Dictionary) -> void:
	pass


func set_room_open(_id: String, _open: bool) -> void:
	pass


func set_room_dissolve(_id: String, _k: float) -> void:
	pass


func set_room_props(_id: String, _k: float) -> void:
	pass


func set_pose(_p: NetrunPose) -> void:
	pose_changed.emit()


func move_to(_p: NetrunPose, _seconds: float) -> void:
	pose_changed.emit()
