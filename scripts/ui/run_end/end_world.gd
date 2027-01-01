class_name EndWorld
extends EndPlace
## A run's end in the one city (storyboards D3, D4; docs/storyboards/WORLD.md): the house of the run's last room in the World's street. The city's
## night stays lit; only this house and the lamps before it go out. DOWN: the corporation's name on its roof comes back on as its only light.
## TAKEN: our own light climbs it. A run that ended in a room starts there: our light in it goes out (or it turns to ours), and the one camera goes
## straight back out of its window to the front.

var world: World = null
## The run's last room (`r<step>_<lane>`).
var room_id := ""
## The house as the street has it (`WorldStreetPlan.row`), and its front's box in the street's straight frame (BU).
var house: Dictionary = {}
var record: Dictionary = {}
## The hall the run ended in, where the camera stands; null when it stands in the street. It goes with this place.
var room: WorldRoom = null
## What the fight left lying over the room goes by a share of 0 .. 1 (`fight_lifts`); empty: nothing lies there.
var lift := Callable()
## Its stage is being carried from one screen to another (`RunEndStage.carry_to`): nothing goes out meanwhile.
var carried := false
## Takes down what the run's page left standing in the street (`WorldRouteRig.leave_standing`): it goes with this place, not with the page.
var stands_with := Callable()
var _find_room := Callable()
var _lit := 0.0  # the room's light and our lime in it as the run ended
var _walked := 0.0
var _way: CameraPath = null
var _hold: Node3D = null  # the straight frame at the house's true place: everything of ours hangs in it
var _from: WorldPose = null
var _hero: WorldPose = null
var _pose_in: WorldPose = null
var _ours: HouseOurs = null
var _sign: ShaderMaterial = null
var _name_up := 0.0  # BU


## `p_world` has the street of the run, and its camera stands where the run ended: in the hall that `find_room` answers with, once
## the street stands (`func() -> WorldRoom`), or before the houses.
func _init(p_world: World, p_room: String, find_room: Callable = Callable()) -> void:
	world = p_world
	room_id = p_room
	_find_room = find_room


func row() -> StringName:
	return edge if room == null else StringName("%s_room" % edge)


func stands() -> bool:
	if world.street == null or world.street.is_done():
		return true
	if not world.street_ready.is_connected(_street_stands):
		world.street_ready.connect(_street_stands)
	return false


func _street_stands(_site: int) -> void:
	world.street_ready.disconnect(_street_stands)
	came.emit()


func build() -> void:
	room = _find_room.call() if _find_room.is_valid() else null
	_from = world.shown()
	if world.street == null:
		return
	house = world.street.plan.house_of(room_id)
	if house.is_empty():
		return
	record = WorldStreetPlan.record(house)
	_hold = Node3D.new()
	_hold.name = "RunEnd"
	_hold.transform = house["place"]
	world.add_place(_hold)
	board.tree_exited.connect(func() -> void:
		if not carried:
			_clear())
	if edge == RunEndStage.TAKEN:
		_hero = _frame(_look.world_taken_at)
		_dress()
	else:
		if edge != RunEndStage.NET:  # they won nothing: no name of theirs comes on
			_hang_name()
		_hero = _frame(_look.world_down_at)
	if room != null:
		_lit = room.light()
		_walked = room.walked()
		_way = room.out_path(world, _hero)
	_pose_in = WorldPose.from(_hero.leaned(1.0 - _look.creep))


## The street's own view, so near that the house, as far up as it is looked at, stands with its middle on `spot` (shares of the picture).
func _frame(spot: Vector2) -> WorldPose:
	var high := _look.world_seen_bu
	var share := _look.world_high
	var metre := world.look.metre
	var p := world.street_pose(float(house["u"]))
	var aspect := board.size.x / maxf(1.0, board.size.y)
	p.wide = high * WorldStreetPlan.BU * metre / share * aspect
	var c: Vector2 = world.street.plan.point(float(house["u"]), float(house["v"]))
	var yaw := deg_to_rad(p.yaw)
	var right := Vector3(sin(yaw), 0.0, cos(yaw))
	p.target = Vector3(c.x * metre, high * 0.5 * WorldStreetPlan.BU * metre, c.y * metre) + right * (0.5 - spot.x) * p.wide + Vector3.UP * (spot.y - 0.5) * p.wide / aspect
	return p


## Their name over the roof on two posts, or on the wall over the run's rooms where the house goes on over the picture; and once more upside down for
## the wet road.
func _hang_name() -> void:
	var word := corp.split(" ")[0].to_upper()
	if word == "":
		return
	var x0 := float(record["x0"])
	var spot := Rect2(x0, float(record["h"]) + _look.name_up_bu, minf(_look.name_wide_bu, float(record["x1"]) - x0), _look.name_high_bu)
	spot.position.x += (float(record["x1"]) - x0 - spot.size.x) * 0.5
	var on_wall := spot.end.y > _look.world_seen_bu
	if on_wall:
		spot = _free_wall(spot.size)
	var mid := spot.get_center().x
	var wide := spot.size.x
	var z0 := spot.position.y
	_name_up = z0
	var row := {"id": "runend", "u0": mid - wide * 0.5, "u1": mid + wide * 0.5, "z0": z0, "z1": z0 + _look.name_high_bu, "d": record["y0"], "axis": 0, "out": -1.0, "emit": 1.0}
	var fonts := StreetR2SignCanvas.load_fonts()
	var c := _look.name_color
	var spec := StreetR2Signs.box(word, "", [c.r, c.g, c.b], wide / _look.name_high_bu, null, StreetR2SignCanvas.make_measure(fonts))
	var mats := WorldStreetMaterials.new()
	StreetR2SignBoards.new(_hold, mats, fonts).add(row, spec, _look.world_out_bu)
	_sign = mats.all[0]
	_sign.set_shader_parameter(&"emit", 0.0)
	var like: ShaderMaterial = world.street.mats[0]
	for key: StringName in [&"street_at", &"street_front", &"street_eye", &"street_haze"]:
		_sign.set_shader_parameter(key, like.get_shader_parameter(key))
	world.street.mats.append(_sign)
	var shown := _hold.get_node("sign_runend") as MeshInstance3D
	var twin := shown.duplicate() as MeshInstance3D
	twin.name = "Wet_runend"
	_hold.add_child(twin)
	twin.custom_aabb = AABB(Vector3(-500, -60, -500), Vector3(1000, 120, 1000))
	twin.set_instance_shader_parameter(&"mirror", 1.0)
	if on_wall:
		return
	var steel := StandardMaterial3D.new()
	steel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steel.albedo_color = Palette.DESK_DARK
	for side: float in [-0.32, 0.32]:
		var post := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12, _look.name_up_bu + _look.name_high_bu, 0.12)
		post.mesh = box
		post.material_override = steel
		post.position = StreetR2Geometry.world([mid + wide * side, float(record["y0"]) - _look.world_out_bu * 0.8, z0 + (_look.name_high_bu - _look.name_up_bu) * 0.5])
		_hold.add_child(post)


## The highest free piece of the wall in the picture for a board of `most` (BU), clear of rooms and of the boards that hang; narrower where it
## has to be. Over everything at the top when there is none.
func _free_wall(most: Vector2) -> Rect2:
	var x0 := float(record["x0"])
	var room := float(record["x1"]) - x0
	var taken: Array[Rect2] = _rooms()
	for b: Array in _boards():
		taken.append(b[0])
	var size := Vector2(most.x, most.y)
	while size.x >= _look.name_least_bu:
		var z := _look.name_top_bu - size.y
		while z > _look.name_top_bu * 0.5:
			for side: float in [0.5, 0.0, 1.0]:
				var r := Rect2(Vector2(lerpf(0.0, room - size.x, side), z), size)
				if taken.all(func(q: Rect2) -> bool: return not q.grow(0.2).intersects(r)):
					return Rect2(r.position + Vector2(x0, 0.0), size)
			z -= 0.25
		size *= 0.9
	return Rect2(Vector2(x0 + (room - most.x) * 0.5, _look.name_top_bu - most.y), most)


## The run's open rooms in this house (BU: from its left corner, up).
func _rooms() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id: String in world.street.fronts.rooms:
		var b: Dictionary = world.street.fronts.bay(id)
		if b["house"] == house["uid"]:
			var q: Array = b["front"]
			out.append(Rect2(float(q[0][0]) - float(record["x0"]), float(q[0][2]), float(q[1][0]) - float(q[0][0]), float(q[2][2]) - float(q[0][2])))
	return out


## The boards that hang on it, the largest first: [rect (as `_rooms`), how far they stand out].
func _boards() -> Array:
	var out: Array = []
	for s: Dictionary in world.street.fronts.signs:
		if s["uid"] == house["uid"]:
			var size := Vector2(float(s["wide"]), float(s["high"])) / WorldStreetPlan.BU
			out.append([Rect2(Vector2(float(s["u"]), float(s["up"])) / WorldStreetPlan.BU - size * 0.5 - Vector2(float(record["x0"]), 0.0), size), 0.1])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		var x: Rect2 = a[0]
		var y: Rect2 = b[0]
		return x.get_area() > y.get_area() if x.get_area() != y.get_area() else x.position < y.position)
	return out


## What our people hang on it.
func _dress() -> void:
	_ours = HouseOurs.new()
	_ours.build_front(record, _rooms(), _boards(), _look.world_out_bu, _look)
	_hold.add_child(_ours)


func _show() -> void:
	if _hold == null or world.street == null:
		return
	var off := _k(&"theirs_off")
	var lamp := _look.name_color * 0.0
	var up := 0.0
	if edge == RunEndStage.TAKEN:
		var lit := HouseOurs.climbed(_k(&"ours_on"), _look)
		var w: Array = _look.times[String(row())]["ours_on"]
		_ours.set_height(_k(&"ours_on"), float(w[1]) - float(w[0]))
		lamp = _look.door_color * (_look.world_door_shine * lit)
		up = _look.world_door_up
	else:
		var on := flicker(_k(&"sign"))
		if _sign != null:
			_sign.set_shader_parameter(&"emit", _look.name_gain * on)
		lamp = _look.name_color * (_look.name_shine * on)
		up = _name_up * WorldStreetPlan.BU
	_light(off, _k(&"ours_on") if edge == RunEndStage.TAKEN else 0.0, lamp, up)
	if lift.is_valid():
		# A room we took lights up before we leave it, a lost one stays dark. Before the room's own light: it can set that too.
		lift.call(_k(&"room" if edge == RunEndStage.TAKEN else &"out"))
	if room != null and is_instance_valid(room):
		if edge == RunEndStage.TAKEN:
			room.set_walked(lerpf(_walked, 1.0, _k(&"room")))
		else:
			room.dark(_k(&"room"), _lit)
	if _way != null:
		var out := _way.at(_k(&"out") * _way.seconds()) as WorldPose
		world.show_from(out.mix(_pose_in, smoothstep(0.0, 1.0, _k(&"creep"))))
		return
	var near := 1.0 if edge in RunEndStage.FROM_FIGHT else smoothstep(0.0, 1.0, _k(&"push"))
	world.show_from(_from.mix(_hero, near).mix(_pose_in, smoothstep(0.0, 1.0, _k(&"creep"))))


func shift(by: Vector2) -> void:
	world.position = by


func home_box() -> Rect2:
	if house.is_empty():
		return Rect2()
	var was := world.shown()
	world.show_from(_pose_in)
	var box := Rect2()
	var plan: WorldStreetPlan = world.street.plan
	for i in 4:
		var u := float(house["u"]) + float(house["wide"]) * (0.5 if i % 2 == 1 else -0.5)
		var at := world.pixel(plan.point(u, float(house["v"])), float(house["high"]) if i > 1 else 0.0)
		box = Rect2(at, Vector2.ZERO) if i == 0 else box.expand(at)
	world.show_from(was)
	return box


func mark_box() -> Rect2:
	if _ours == null or _ours.mark == null:
		return Rect2()
	var half := (_ours.mark.mesh as QuadMesh).size * 0.5
	var box := Rect2()
	for i in 4:
		var at: Vector2 = world.camera.project(_ours.mark.global_transform * Vector3(half.x * (1.0 if i % 2 == 1 else -1.0), half.y * (1.0 if i > 1 else -1.0), 0.0))
		box = Rect2(at, Vector2.ZERO) if i == 0 else box.expand(at)
	return box


func leave(k: float) -> void:
	if k >= 1.0:
		_clear()


## Everything of the end goes, and the house has its own light again.
func _clear() -> void:
	if stands_with.is_valid():
		stands_with.call()
	stands_with = Callable()
	if _hold == null:
		return
	if is_instance_valid(world):
		world.position = Vector2.ZERO
		if world.street != null:
			world.street.mats.erase(_sign)
			_light(0.0, 0.0, _look.name_color * 0.0, 0.0)  # no lamp
	if is_instance_valid(room):
		room.leave()
	room = null
	_way = null
	if is_instance_valid(_hold):
		_hold.queue_free()
	_hold = null


## Their light on the house is out by `dark`, ours has climbed `ours` of it, and one `lamp` hangs `up` metres high.
func _light(dark: float, ours: float, lamp: Color, up: float) -> void:
	world.street.set_front_light(room_id, dark, ours)
	world.street.set_front_lamp(room_id, lamp, up)


## What the way into a fight's room left over the picture of `view`, as something that lifts: its dimming, the dark behind the ring,
## the street outside without power.
static func fight_lifts(view: WorldRouteView) -> Callable:
	var tint := view.modulate
	var pool := view.passage_pool_now()
	var power := view.passage_power_now()
	return func(share: float) -> void:
		if not is_instance_valid(view):
			return
		view.modulate = tint.lerp(Palette.NO_TINT, share)
		if pool > 0.0:
			view.passage_pool(pool * (1.0 - share))
		if power > 0.0:
			view.passage_power(power * (1.0 - share))
