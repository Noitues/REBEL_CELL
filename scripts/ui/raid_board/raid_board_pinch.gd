class_name RaidBoardPinch
extends RaidBoardPart
## A JAM alone, seen from close: it is about one of those it holds. The cars before and behind that one rush in on the green light; the one behind
## takes its legs, the one before it stops at its knees with the headlights in its face, and between the two bumpers it beats on the hood. Behind
## each the next ones close up bumper to bumper, and the camera draws back to that queue. The rest of the traffic is RaidBoardJam's. Its lists and times are in content/config/raid_shots/hold.tres. View only.

const FACED := "TROOPER"
## A car's lamps, in its lengths: how far to the side, how high, how far before its middle.
const LAMP := Vector3(0.14, 0.17, 0.47)
const SPARKS := 22

var _cars: Array[Dictionary] = []  # {node, to: where it stops (city), way: it drives, after: seconds after the first touch}
var _lamps: RaidBoardTorches
var _hidden: Array[Array] = []  # [multimesh, car, what its shader was told]: cars of the jam in whose place these stand
var _n0 := -1  # the corner of the trap
var _who := -1
var _spot := Vector2.INF
var _touched := 0


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_end()


func finishes() -> void:
	_end()


func leave(phase: StringName) -> void:
	if phase == EVENT:
		_end()


func _mine() -> bool:
	return view.what().get("what", &"") == RaidBoardEvent.TRAP and view.what().get("name", &"") == &"JAM" and bool(view.what()["dives"]) and not view.marks.caught.is_empty()


## Of those the jam at corner `n` of frame `f` gets: the nearest that has a face, when no other is much nearer; else the nearest.
func subject(f: Dictionary, n: int) -> int:
	var line := RaidBoardVoice.in_turn(view.model, f, n, view.marks.caught)
	if line.is_empty():
		return -1
	var near := _off(f, line[0], n)
	for id in line:
		if RaidBoardRams.unit_of(f, id)["kind"] == FACED and _off(f, id, n) < near + _n(&"PINCH_FACED"):
			return id
	return line[0]


func _off(f: Dictionary, id: int, n: int) -> float:
	return view.model.corners[int(RaidBoardRams.unit_of(f, id)["corner"])].distance_to(view.model.corners[n])


func _unit() -> Dictionary:
	var f := view.marks.coming()
	return RaidBoardRams.unit_of(f, subject(f, int(view.what()["corner"])))


## Where unit `u` stands down there (city point).
func _at(u: Dictionary) -> Vector2:
	return _spot if _spot != Vector2.INF else view.model.corners[int(u["corner"])]


## The one it is about stands in the middle of its corner: the cars that met there make room for its own two.
func places(spots: Dictionary, now: Dictionary) -> void:
	if _mine() and view.at_event():
		var id := subject(view.marks.coming(), int(view.what()["corner"]))
		RaidBoardDark.foremost(view.model, spots, now, id)
		if spots.has(id):
			spots[id] = view.model.corners[int(RaidBoardRams.unit_of(now, id)["corner"])]


## The way (city, 1 long) the street runs that unit `u` wants to go on by.
func _street(u: Dictionary) -> Vector2:
	var to := int(u["next"]) if int(u["next"]) >= 0 else int(u["came"])
	var path := view.model.path([int(u["corner"]), to])
	return (path[1] - path[0]).normalized() if path.size() > 1 else Vector2.RIGHT


## The way (city, 1 long) the camera looks: across that street, a little into its face.
func ahead() -> Vector2:
	var way := _street(_unit())
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var across := way.orthogonal()
	if across.dot(Vector2(cos(yaw), -sin(yaw))) < 0.0:
		across = -across
	return (across - way * tan(deg_to_rad(_n(&"PINCH_FACES")))).normalized()


func behind() -> float:
	if not _mine():
		return INF
	var way := ahead()
	return wrapf(rad_to_deg(atan2(-way.y, way.x)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)


## "pinch": the one it is about, whole, and the two cars that have it.
func points(what: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	if what != "pinch" or not _mine():
		return out
	var u := _unit()
	var at := _at(u)
	var way := ahead()
	var street := _street(u)
	var tall := view.look.body_high * view.look.low_bulk
	var long := view.look.car_long * view.look.low_bulk
	out.append_array([at + way * tall * _n(&"PINCH_HIGH"), at - way * tall * 0.3, at + street * (long + _n(&"PINCH_ROOM")), at - street * (long + _n(&"PINCH_ROOM"))])
	return out


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_end()
	if jump or before.is_empty() or Settings.reduce_motion or not view.at_event() or not _mine():
		return
	_n0 = int(view.what()["corner"])
	if not view.stage.props.jam.piles.has(_n0):
		return
	var u := _unit()
	_who = int(u["id"])
	_spot = view.marks.spots().get(_who, _at(u))
	var street := _street(u)
	var long := view.look.car_long * view.look.low_bulk
	var line: Array[Array] = [[-1.0, 0.0, _n(&"PINCH_BEHIND")], [1.0, _n(&"PINCH_SECOND"), _n(&"PINCH_BEFORE")]]
	for i in int(_n(&"PINCH_QUEUE")):
		for k in 2:
			line.append([line[k][0], float(line[k][1]) + _n(&"PINCH_CLOSES") * (i + 1), float(line[k][2]) + long * _n(&"PINCH_APART") * (i + 1)])
	for q: Array in line:
		var way := -street * float(q[0])
		var to := _spot + street * float(q[0]) * (long * 0.5 + float(q[2]))
		var node := view.stage.props.jam.stand_still([[to, way.rotated(_n(&"PINCH_SKEW") * float(q[0]) * (1.0 if _cars.size() < 2 else RaidBoardEffects.luck(_cars.size()) - 0.5)), 20.0, RaidBoardJam.UP]] as Array[Array])
		node.multimesh.set_instance_custom_data(0, RaidBoardJam.told([to, way, 20.0, RaidBoardJam.UP], int(_n(&"PINCH_PAINT")) * (_cars.size() + 1)) if _cars.size() != 1 else Color(20.0, _n(&"PINCH_PALE"), RaidBoardJam.UP, 0.0))  # its dark legs stand before the second one: that is pale
		view.stage.add_to_city(node)
		_cars.append({"node": node, "to": to, "way": way, "after": q[1]})
	_lamps = RaidBoardTorches.new(view.look)
	view.stage.add_to_city(_lamps)
	_clear_the_way(street, long)
	_drive()


## No other car of the jam stands or comes through where these do.
func _clear_the_way(street: Vector2, long: float) -> void:
	var far := long * (1.1 + _n(&"PINCH_QUEUE") * _n(&"PINCH_APART"))
	var a := _spot - street * far
	var b := _spot + street * far
	for q: Dictionary in view.stage.props.jam.piles.values():
		var mm := (q["node"] as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var place: Vector2 = q["spots"][i][0]
			if float(q["spots"][i][3]) > 1.5 and place.distance_to(Geometry2D.get_closest_point_to_segment(place, a, b)) < long * _n(&"PINCH_CLEAR"):
				var was := mm.get_instance_custom_data(i)
				_hidden.append([mm, i, was])
				mm.set_instance_custom_data(i, Color(was.r, was.g, was.b, 1.0))


## Seconds since the first bumper touched, less than 0: until it does.
func since() -> float:
	var pile: Dictionary = view.stage.props.jam.piles.get(_n0, {})
	return INF if pile.is_empty() else float(pile["age"]) - float(pile["contact"])


func advance(_delta: float) -> void:
	if _cars.is_empty():
		return
	if view.stage.near() <= 0.02:
		_end()
		return
	_drive()


## The cars come as fast as they can, brake over the last length, and give one more jerk.
func _drive() -> void:
	var t := since()
	var shine: Array[Array] = []
	var glare := PackedVector4Array()
	var long := view.look.car_long * view.stage.bulk
	for i in _cars.size():
		var q := _cars[i]
		var on := t - float(q["after"])
		var left := clampf(-on / _n(&"PINCH_COMES"), 0.0, 1.0)
		var way: Vector2 = q["way"]
		var jerk := _n(&"PINCH_JERK") * (exp(-on * 7.0) * sin(on * 22.0) if on > 0.0 else 0.0)
		var by := way * (-_n(&"PINCH_FROM") * pow(left, 1.2) + jerk)
		var node: MultiMeshInstance3D = q["node"]
		var mat: ShaderMaterial = node.material_override
		mat.set_shader_parameter(&"bulk", view.stage.bulk)
		mat.set_shader_parameter(&"over", lerpf(RaidBoardJam.OVER, 0.4, view.stage.props.low))
		node.position = Vector3(by.x, 0.0, by.y) * view.look.metre
		node.visible = left < 1.0
		if on >= 0.0 and i >= _touched:
			_touched = i + 1
			if i < 2:  # no dust: nothing may hide where they have it
				view.stage.props.debris.sparks(view.stage.props.world((q["to"] as Vector2) + way * long * 0.5, long * 0.2), SPARKS, Vector3(way.x, 0.4, way.y))
		if left >= 1.0:
			continue
		var mid := (q["to"] as Vector2) + by
		for side: float in [-1.0, 1.0]:
			var lamp := mid + way * long * LAMP.z + way.orthogonal() * side * long * LAMP.x
			shine.append([view.stage.props.world(lamp, long * LAMP.y), way.rotated(side * 0.05), _n(&"PINCH_LAMP")])
		var nose := (mid + way * long * LAMP.z) * view.look.metre
		glare.append(Vector4(nose.x, nose.y, way.x, way.y))
	_lamps.shine(shine, view.stage.figures.facing.z)
	view.stage.props.jam.glare = glare
	var front := _cars[1]
	var from: Vector2 = front["to"]
	var on := smoothstep(-_n(&"PINCH_COMES"), 0.0, t - float(front["after"]))
	view.stage.figures.glow_at = Vector4(from.x * view.look.metre, _n(&"PINCH_LIT_HIGH") * view.look.metre, from.y * view.look.metre, _n(&"PINCH_REACH") * view.look.metre)
	view.stage.figures.glow_color = view.look.lamp.srgb_to_linear() * _n(&"PINCH_LIGHT") * on * lerpf(1.0, 0.4, smoothstep(0.0, 0.3, t))  # its legs keep their ink


## It has seen them come; its legs go from under it, over the hood before it; then it beats on that.
func stands(units: Dictionary, _delta: float) -> void:
	if _cars.is_empty() or not units.has(_who):
		return
	var q: Dictionary = units[_who]
	var street := -(_cars[1]["way"] as Vector2)
	var t := since()
	q["at"] = _spot + street * _n(&"PINCH_SHOVES") * (1.0 - exp(-maxf(0.0, t) * 14.0))
	q["look"] = street
	q["aims"] = true
	if q["unit"]["kind"] != FACED:
		q["white"] = t >= 0.0 and t < view.look.hit_hold  # one with legs keeps their ink: the light of the hit is enough
		return
	q["heeds"] = _n(&"PINCH_HEEDS")
	if t < 0.0:
		q["does"] = "DAZZLED"
		q["since"] = maxf(0.0, t + _n(&"PINCH_SEES"))
		q["from"] = _cars[1]["to"]
		if t < -_n(&"PINCH_SEES"):
			q.erase("does")
		return
	var falls := exp(-pow(maxf(0.0, t - 0.1) / _n(&"PINCH_FALLS"), 4.0))
	if falls > 0.05:
		var hit := (1.0 - exp(-t * 16.0)) * falls
		q["pose"] = {"turn": Vector3(0.85, 0.0, 0.18) * hit, "hip": Vector3(0.0, -0.14, 0.16) * hit, "head": Vector3(-0.5, 0.2, 0.0) * hit, "free": hit, "hand": Vector3(0.4, 0.75, 0.75), "gun": Vector3(-0.7, 0.35, 0.0) * hit,
			"rear": Vector3(0.08, 0.22, -0.12) * hit, "lead": Vector3(0.05, 0.1, -0.06) * hit}
		return
	q["does"] = "BANGS"
	q["since"] = t - _n(&"PINCH_FALLS")
	q["from"] = _cars[1]["to"]


func _end() -> void:
	for q in _hidden:
		if is_instance_valid(q[0]):
			(q[0] as MultiMesh).set_instance_custom_data(q[1], q[2])
	_hidden.clear()
	_who = -1
	_spot = Vector2.INF
	_touched = 0
	if _cars.is_empty():
		return
	for q in _cars:
		(q["node"] as Node).queue_free()
	_cars.clear()
	_lamps.queue_free()
	_lamps = null
	view.stage.props.jam.glare = PackedVector4Array()
	view.stage.figures.glow_at = Vector4.ZERO
