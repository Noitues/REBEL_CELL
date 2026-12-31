class_name RaidBoardMarket
extends RaidBoardPart
## Package 6 of the raid board, the MARKET: its roadblock is a stall under a striped awning, and MARKET DAY (docs/storyboards/raid/market_day.md): the
## trap goes off as it always does, then strings of bulbs run from the stall down every street, one block further, and what holds them comes behind the
## lights. The star of lights stands until nobody is held any more. Lists and numbers are in content/config/raid_shots/above.tres. View only.

const WORD := "MARKET DAY"
const BULBS := preload("res://shaders/raid_board/raid_bulbs.gdshader")
const FULL := 1.0e5
## The stall, in heights of a roadblock: how wide, how deep and how high it is, and how many stripes its awning has.
const STALL := Vector3(2.9, 1.9, 0.95)
const STRIPES := 9
const POLE := 0.07
const CRATE := 0.42
const COUNTER := 0.62
## The bulbs under its awning.
const HUNG := 8
const HUNG_BIG := 0.1
const FLUNG := 14
const ALONG := 24
## The last car: how far (metres) it comes from, how far round (radians) it is flung as it strikes, and who it strikes stands this far (car lengths) from its middle.
const LAST_FROM := 150.0
const LAST_SPINS := 0.9
const LAST_NEAR := 0.85
## The lane it comes by (share of a street's half), that nobody of the jam stands in.
const LANE_AT := 0.45
## The bonnet of the car it strikes: how large its slab is (of the slab's size, in car lengths), how long that makes it, and where it hangs. A taxi is a car whose number is in TAXI, as in raid_car.gdshader. And so many splinters fly from each car.
const BONNET := Vector3(0.25, 0.42, 0.08)
const BONNET_LONG := 0.32
const HINGE := Vector3(0.0, 0.2, 0.2)
const TAXI := Vector2(0.24, 0.42)
const GLASS := 22
const BONNET_LIGHT := 1.9
const BAY := Vector3(0.32, 0.01, 0.2)
## Cars are drawn so far (world units) towards the camera (RaidBoardJam): what is fixed to one goes with it.
const CAR_OVER := 0.4
const BONNET_OVER := 3.0

var _t := INF  # seconds since the trap went off; INF: none is on
var _starts := 0.0  # when the lights leave the stall
var _speed := 1.0  # metres a second
var _front := 0.0
var _us: Array = []
var _due: Dictionary = {}  # unit id -> second the lights have brought it what holds it
var _corners: Dictionary = {}  # corner one block further where somebody is caught -> second it closes there
var _loop := PackedVector2Array()
var _stall := Vector2.INF
var _flung: Dictionary = {}  # corner -> true: the foam has come there
var _kind := ""
var _lights: Node3D
var _crowd: RaidBoardPassers
var _booths: Array[MeshInstance3D] = []  # more stalls by the road, and in their "far" when the lights are there
var _mats: Array[ShaderMaterial] = []
var _goes := -1.0  # seconds the star is going out; less than 0: it is not
var _piles: Array[int] = []  # corners with cars of ours
var _mesh: ArrayMesh
var _stuck := -1  # who stands nearest to the stall
var _slams := INF  # when the last car strikes
var _slammed := false
var _last_way := PackedVector2Array()  # the way it comes (city)
var _last: MultiMeshInstance3D
var _wreck: Dictionary = {}  # the car of the jam it is thrown against: mm, i, from: how it stood, stands: how it does now, way: where it is pushed, side: how it is spun
var _bonnet: MeshInstance3D
var _bay: MeshInstance3D  # what is black under it


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_clear()


func _clear() -> void:
	if _lights != null:
		_lights.queue_free()
	_lights = null
	if _crowd != null:
		_crowd.queue_free()
	_crowd = null
	for booth in _booths:
		booth.queue_free()
	_booths.clear()
	_mats.clear()
	_t = INF
	_goes = -1.0
	_us = []
	_due.clear()
	_corners.clear()
	_flung.clear()
	_piles.clear()
	_loop.clear()
	_stall = Vector2.INF
	_stuck = -1
	_slams = INF
	_slammed = false
	if _last != null:
		_last.queue_free()
	_last = null
	if _bonnet != null:
		_bonnet.queue_free()
		_bay.queue_free()
	_bonnet = null
	_bay = null
	_wreck = {}
	view.stage.lamps.erase(&"stall")
	view.stage.lamps.erase(&"last")


## The combo of frame `now`, empty when it has none.
static func of(now: Dictionary) -> Dictionary:
	for c: Dictionary in now.get("combos", []):
		if c["word"] == WORD:
			return c
	return {}


## The stall that helps the trap at corner `n` of frame `now`: the nearest, of two as near the one with the lower number; -1: none.
static func stall_of(model: RaidBoardModel, now: Dictionary, n: int) -> int:
	var out := -1
	var least := INF
	for e: float in now.get("stalls", []):
		var far := model.middle(int(e))[0].distance_to(model.corners[n])
		if far < least - 0.01 or (absf(far - least) <= 0.01 and int(e) < out):
			least = far
			out = int(e)
	return out


## The streets the lights of the stall in street `stall` run down: all that meet at one of `area` (the trap's own reach), and on until every corner of
## `caught` is reached. {streets: [street, metres run where it begins, from its end b, the metres of it that are left out before]..., far: corner -> metres}.
static func star(model: RaidBoardModel, stall: int, area: Array[int], caught: Array[int]) -> Dictionary:
	var all: Array = model.data["streets"]
	var inside := {}
	for n in area:
		inside[n] = true
	var on := {stall: true}
	for hop in all.size():
		var next := inside.duplicate()
		for e in all.size():
			var a := int(all[e]["a"])
			var b := int(all[e]["b"])
			if inside.has(a) or inside.has(b):
				on[e] = true
				next[a] = true
				next[b] = true
		var grew := next.size() > inside.size()
		inside = next
		if not grew or caught.all(func(n: int) -> bool: return inside.has(n)):
			break
	var streets: Array[int] = []
	for e: int in on:
		streets.append(e)
	IdSort.sort_ids(streets)
	var half := PencilShapes.length_of(model.course(stall)) * 0.5
	var far := {int(all[stall]["a"]): half, int(all[stall]["b"]): half}
	for again in streets.size():
		for e in streets:
			var long := PencilShapes.length_of(model.course(e))
			for q: Array in [[int(all[e]["a"]), int(all[e]["b"])], [int(all[e]["b"]), int(all[e]["a"])]]:
				if far.has(q[0]) and float(far[q[0]]) + long < float(far.get(q[1], INF)):
					far[q[1]] = float(far[q[0]]) + long
	var out: Array[Array] = [[stall, 0.0, false, half], [stall, 0.0, true, half]]
	for e in streets:
		var a := float(far.get(int(all[e]["a"]), INF))
		var b := float(far.get(int(all[e]["b"]), INF))
		if e != stall and minf(a, b) < INF:
			out.append([e, minf(a, b), b < a, 0.0])
	return {"streets": out, "far": far}


## The stall stands where the roadblock would.
func _dress(now: Dictionary) -> void:
	var walls := view.stage.props.walls
	for e: float in now.get("stalls", []):
		var node: MeshInstance3D = walls.standing.get(int(e))
		if node == null or node.mesh == _mesh:
			continue
		if _mesh == null:
			_mesh = _build()
		node.mesh = _mesh
		(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", _n(&"STALL_WEAR"))
		(node.material_override as ShaderMaterial).set_shader_parameter(&"blink", 0.0)


func _build() -> ArrayMesh:
	var look := view.look
	var parts := RaidBoardParts.new(1.0)
	var wood := look.rust.lerp(look.pavement, 0.25)
	var cloth: Array[Color] = [Palette.STICKER_DIE_CUT, look.rust.lightened(0.12)]
	var w := STALL.x * 0.5
	var d := STALL.z * 0.5
	parts.box(Vector3(0, COUNTER * 0.5, 0), Vector3(STALL.x * 0.86, COUNTER, STALL.z * 0.5), wood.darkened(0.35))
	parts.box(Vector3(0, COUNTER, 0.04), Vector3(STALL.x * 0.92, 0.07, STALL.z * 0.62), wood)
	for x: float in [-w * 0.95, w * 0.95]:
		for z: float in [-d, d]:
			parts.box(Vector3(x, STALL.y * 0.5, z), Vector3(POLE, STALL.y, POLE), wood.darkened(0.5))
	for i in 5:  # what it sells
		var x := lerpf(-w * 0.7, w * 0.7, i / 4.0)
		parts.box(Vector3(x, COUNTER + CRATE * 0.36, 0.02), Vector3(CRATE, CRATE * 0.6, CRATE), wood.lightened(0.12 * (i % 2)), Vector3(0, 0.12 * (i % 3 - 1), 0))
		parts.box(Vector3(x, COUNTER + CRATE * 0.7, 0.02), Vector3(CRATE * 0.8, CRATE * 0.2, CRATE * 0.8), look.bins[i % look.bins.size()].lightened(0.3))
	for q: Vector3 in [Vector3(-w * 0.62, 0, d * 1.25), Vector3(-w * 0.2, 0, d * 1.4), Vector3(w * 0.55, 0, d * 1.3)]:  # crates before it
		parts.box(q + Vector3.UP * CRATE * 0.5, Vector3.ONE * CRATE, wood.darkened(0.1), Vector3(0, q.x, 0))
	var wide := STALL.x * 1.08 / STRIPES
	for i in STRIPES:
		var x := (i - (STRIPES - 1) * 0.5) * wide
		parts.box(Vector3(x, STALL.y + 0.1, 0.0), Vector3(wide, 0.07, STALL.z * 1.5), cloth[i % 2], Vector3(0.32, 0, 0))
		parts.box(Vector3(x, STALL.y - 0.26, STALL.z * 0.71), Vector3(wide, 0.24, 0.05), cloth[i % 2])
	var warm := look.lamp
	warm.a = RaidBoardParts.LAMP
	for i in HUNG:
		var s := (i + 0.5) / HUNG
		parts.box(Vector3(lerpf(-w, w, s), STALL.y - 0.5 - 0.12 * sin(PI * s), STALL.z * 0.74), Vector3.ONE * HUNG_BIG, warm, Vector3(0.6, 0.7, 0))
	return parts.commit()


## The middle of the stall, or everyone it is about: those the trap has, the trap and the stall.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	var c := of(frame)
	if c.is_empty() or not what in ["victim", "maker"]:
		return PackedVector2Array()
	var e := stall_of(view.model, frame, int(c["corner"]))
	var out := PackedVector2Array([view.model.middle(e)[0]]) if e >= 0 else PackedVector2Array()
	if what == "victim":
		out.append(view.model.corners[int(c["corner"])])
		for u: Dictionary in frame["units"]:
			if (c["us"] as Array).has(u["id"]) and int(u["corner"]) >= 0 and not u["out"]:
				out.append(view.marks.spots().get(int(u["id"]), view.model.corners[int(u["corner"])]))
	return out


## "ahead": the stall and who is stuck nearest to it.
func points(what: String) -> PackedVector2Array:
	return PackedVector2Array([_stall, view.marks.spots()[_stuck]]) if what == "ahead" and _t < INF and view.marks.spots().has(_stuck) else PackedVector2Array()


func loop_round(combo: Dictionary) -> PackedVector2Array:
	return _loop.duplicate() if combo["word"] == WORD else PackedVector2Array()


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_dress(now)
	var c := of(now)
	if c.is_empty():
		_stays(now)
		return
	_clear()
	var n := int(c["corner"])
	var e := stall_of(view.model, now, n)
	if e < 0:
		return
	_us = c["us"]
	_stall = view.model.middle(e)[0]
	var area: Array[int] = [n]
	for key: String in ["jams", "foams"]:
		for z: Dictionary in now[key]:
			if int(z["at"]) == n:
				_kind = "JAM" if key == "jams" else "FOAM"
				for q: float in z["area"]:
					if not area.has(int(q)):
						area.append(int(q))
	var caught: Array[int] = []
	for u: Dictionary in now["units"]:
		if _us.has(u["id"]) and int(u["corner"]) >= 0 and not caught.has(int(u["corner"])):
			caught.append(int(u["corner"]))
	IdSort.sort_ids(caught)
	var way := star(view.model, e, area, caught)
	_hang(way["streets"])
	_find_stuck(now)
	_loop = PackedVector2Array([_stall, view.marks.spots()[_stuck], view.stage.city_point(view.stage.pixel(view.marks.spots()[_stuck]) + Vector2.UP * view.stage.px(view.look.body_high * view.look.low_bulk))]) if _stuck >= 0 else looks("victim", now)
	var mid := PencilShapes.bounds(_loop).get_center()
	for i in _loop.size():  # a round line through the outermost would cross them
		_loop[i] = mid + (_loop[i] - mid) * _n(&"LOOP_WIDE")
	var at_once := jump or before.is_empty() or Settings.reduce_motion or not view.at_event()
	_t = 0.0
	_starts = view.stage.props.jam.contact() + _n(&"LIGHTS_AFTER") if _kind == "JAM" else _n(&"LIGHTS_AFTER")
	var most := 1.0
	for q in caught:
		most = maxf(most, float(way["far"].get(q, 0.0)))
	_speed = most / _n(&"LIGHTS_TAKE")
	for q in caught:
		if not area.has(q):
			_corners[q] = 0.0 if at_once else _starts + float(way["far"].get(q, 0.0)) / _speed + _n(&"LIGHTS_THEN")
	if at_once:
		_t = FULL
	else:
		_catch(now)
		_send_last(now)
		if _last != null:
			_slams = _lights_there() + _n(&"LAST_AFTER")
	_fill(now)
	_follow(at_once)
	_front = FULL if at_once else -1.0
	_clear_round_stall()
	_light()


## The market fills the road round who is stuck: more stalls at its sides and a crowd of light between them, but for the lane the last car comes by.
func _fill(now: Dictionary) -> void:
	if _stuck < 0 or not view.marks.spots().has(_stuck):
		return
	var n := int(RaidBoardRams.unit_of(now, _stuck)["corner"])
	var high := view.look.body_high * view.look.low_bulk
	var keeps: Array[Vector3] = [Vector3(_stall.x, _stall.y, high * 0.8)]
	for u: Dictionary in now["units"]:
		if not u["out"] and view.marks.spots().has(int(u["id"])):
			var at: Vector2 = view.marks.spots()[int(u["id"])]
			keeps.append(Vector3(at.x, at.y, high * _n(&"CROWD_ROOM")))
	for k in ALONG if _last_way.size() > 1 else 0:
		var p := RaidBoardMarks.along(_last_way, PencilShapes.length_of(_last_way) * k / float(ALONG - 1))
		keeps.append(Vector3(p.x, p.y, _n(&"LAST_ROOM") * 1.7))
	var lines: Array[PackedVector2Array] = []
	for s in (view.model.data["streets"] as Array).size():
		var q: Dictionary = view.model.data["streets"][s]
		if (int(q["a"]) == n or int(q["b"]) == n) and q["kind"] != "tunnel":
			var line := view.model.course(s).duplicate()
			if int(q["b"]) == n:
				line.reverse()
			lines.append(line)
	var half := view.look.road_half * _n(&"BULB_ASIDE")
	var stalls := RaidBoardPassers.places(lines, _stall, half, _n(&"BOOTHS_FAR"), half * 1.9, keeps)
	stalls = stalls.filter(func(q: Vector3) -> bool: return _beside(Vector2(q.x, q.y), high * _n(&"BOOTH_ROOM")))
	if _mesh == null:
		_mesh = _build()
	for q in stalls.slice(0, int(_n(&"BOOTHS"))):
		var booth := MeshInstance3D.new()
		booth.mesh = _mesh
		booth.material_override = RaidBoardParts.skin(high * _n(&"BOOTH_HIGH") * view.look.metre, RaidBoardProps.ORDER, true)
		var eye := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
		booth.transform = Transform3D(Basis(Vector3.UP, atan2(-cos(eye), sin(eye)) + 0.5 * (RaidBoardEffects.luck(_booths.size() + 3) - 0.5)).scaled(Vector3.ONE * high * _n(&"BOOTH_HIGH") * view.look.metre), view.stage.props.world(Vector2(q.x, q.y), RaidBoardFigures.ROAD))
		booth.set_meta(&"far", q.z)
		booth.visible = false
		view.stage.add_to_city(booth)
		_booths.append(booth)
		keeps.append(Vector3(q.x, q.y, high * _n(&"BOOTH_HIGH") * 1.2))
	_crowd = RaidBoardPassers.new(view.look, RaidBoardPassers.places(lines, _stall, half, _n(&"CROWD_FAR"), _n(&"CROWD_APART"), keeps), high * _n(&"CROWD_HIGH"))
	view.stage.add_to_city(_crowd)


## Whether a stall at `p` leaves `room` metres round who is stuck, and does not stand before it in the picture.
func _beside(p: Vector2, room: float) -> bool:
	var spot: Vector2 = view.marks.spots()[_stuck]
	var eye := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var off := p - spot
	return off.length() > room and (off.dot(Vector2(-cos(eye), sin(eye))) < 0.0 or absf(off.dot(Vector2(sin(eye), cos(eye)))) > room * 1.5)


## Who that is held stands nearest to the stall, of two as near the lower id.
func _find_stuck(now: Dictionary) -> void:
	_stuck = -1
	var least := INF
	for u: Dictionary in now["units"]:
		var id := int(u["id"])
		if int(u["hold"]) <= 0 or u["out"] or not view.marks.spots().has(id):
			continue
		var far := (view.marks.spots()[id] as Vector2).distance_to(_stall)
		if far < least - 0.01 or (absf(far - least) <= 0.01 and id < _stuck):
			least = far
			_stuck = id


## One more car comes down a street that meets there, the one that is seen best, and shuts the last gap.
func _send_last(now: Dictionary) -> void:
	if _stuck < 0 or _kind != "JAM":
		return
	var n := int(RaidBoardRams.unit_of(now, _stuck)["corner"])
	var spot: Vector2 = view.marks.spots()[_stuck]
	var best := -INF
	for s in (view.model.data["streets"] as Array).size():
		var q: Dictionary = view.model.data["streets"][s]
		if (int(q["a"]) != n and int(q["b"]) != n) or q["kind"] == "tunnel":
			continue
		var line := view.model.course(s).duplicate()
		if int(q["b"]) == n:
			line.reverse()
		var out := (PencilShapes.trim(line, 0.0, 30.0)[-1] - line[0]).normalized()
		var clear := absf(view.stage.pixel(line[0] + out).x - view.stage.pixel(line[0]).x) + (view.stage.pixel(line[0] + out).y - view.stage.pixel(line[0]).y) * 1.5
		if out.dot((_stall - line[0]).normalized()) < 0.8 and clear > best + 0.001:
			best = clear
			var aside := out.orthogonal() * view.look.road_lane * LANE_AT
			if view.stage.pixel(line[0] + aside).y < view.stage.pixel(line[0]).y:
				aside = -aside  # the lane that is seen before the other
			_last_way = PencilShapes.trim(line, 0.0, minf(LAST_FROM, PencilShapes.length_of(line)))
			for k in _last_way.size():
				_last_way[k] += aside
			_last_way[0] = spot + (out * 2.0 + aside.normalized()).normalized() * view.look.car_long * view.look.low_bulk * LAST_NEAR
	if _last_way.size() < 2:
		return
	_last_way.reverse()
	_clear_lane()
	_last = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = RaidBoardDebris.mesh_of(RaidBoardJam.SEDAN)
	GlLight.fill(mm, 1)
	var paint := Palette.CLEAR
	paint.g = _n(&"LAST_PAINT")
	mm.set_instance_custom_data(0, paint)
	_last.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = RaidBoardJam.CAR
	mat.render_priority = RaidBoardProps.ORDER
	mat.set_shader_parameter(&"hazard", view.look.jam)
	mat.set_shader_parameter(&"age", RaidBoardProps.ALL)
	mat.set_shader_parameter(&"over", CAR_OVER)
	_last.material_override = mat
	_last.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	_last.visible = false
	view.stage.add_to_city(_last)
	_find_wreck(spot)


## The lane it comes by is the gap the jam has left.
func _clear_lane() -> void:
	for q: Dictionary in view.stage.props.jam.piles.values():
		for i in (q["spots"] as Array).size():
			if _in_lane(q["spots"][i][0]):
				(q["node"] as MultiMeshInstance3D).multimesh.set_instance_custom_data(i, RaidBoardJam.told(q["spots"][i], i, true))


func _in_lane(at: Vector2) -> bool:
	for k in _last_way.size() - 1:
		if Geometry2D.get_closest_point_to_segment(at, _last_way[k], _last_way[k + 1]).distance_to(at) < _n(&"LAST_ROOM"):
			return true
	return false


## The car of the jam that stands nearest to who is struck, on the side it is thrown to: it takes the blow too, and its bonnet springs up.
func _find_wreck(spot: Vector2) -> void:
	var to := (spot - _last_way[-1]).normalized()
	var least := INF
	for q: Dictionary in view.stage.props.jam.piles.values():
		for i in (q["spots"] as Array).size():
			var car: Array = q["spots"][i]
			var far := (car[0] as Vector2).distance_to(spot)
			if float(car[3]) > 1.0 and not _in_lane(car[0]) and ((car[0] as Vector2) - spot).dot(to) > 0.0 and far < least - 0.01:
				least = far
				_wreck = {"mm": (q["node"] as MultiMeshInstance3D).multimesh, "i": i, "from": view.stage.props.jam.stands(car), "way": to}
	if _wreck.is_empty():
		return
	var turned := (_wreck["from"] as Transform3D).basis.z  # it is spun the way that shows us its bonnet
	var lowest := -INF
	for side: float in [-1.0, 1.0]:
		var nose := turned.rotated(Vector3.UP, side * _n(&"WRECK_TURNS"))
		var high := view.stage.pixel(spot + Vector2(nose.x, nose.z)).y
		if high > lowest:
			lowest = high
			_wreck["side"] = side
	_bonnet = MeshInstance3D.new()
	_bonnet.mesh = RaidBoardDebris.mesh_of(RaidBoardDebris.SLABS[0])
	var skin := RaidBoardParts.skin(view.look.car_long * view.look.low_bulk * view.look.metre * BONNET.x, RaidBoardProps.ORDER, true)
	var kind := fposmod(RaidBoardEffects.luck(int(_wreck["i"]) + 7) * 13.7, 1.0)
	var tone := (view.look.lamp if kind > TAXI.x and kind < TAXI.y else view.look.pavement).srgb_to_linear() * BONNET_LIGHT
	skin.set_shader_parameter(&"paint_all", Vector3(tone.r, tone.g, tone.b))
	for m: ShaderMaterial in [skin, skin.next_pass]:
		var key := &"line" if m == skin else &"width"
		m.set_shader_parameter(key, float(m.get_shader_parameter(key)) * 0.4)
	_bonnet.material_override = skin
	_bonnet.visible = false
	view.stage.add_to_city(_bonnet)
	_bay = MeshInstance3D.new()
	var hole := BoxMesh.new()
	hole.size = BAY
	_bay.mesh = hole
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	black.albedo_color = Palette.VINYL_INK
	black.render_priority = RaidBoardProps.ORDER + 1
	_bay.material_override = black
	_bay.visible = false
	view.stage.add_to_city(_bay)


## The struck car `after` seconds after the blow: pushed, turned and tipped over its wheels, its bonnet up.
func _shake_wreck(after: float) -> void:
	if _wreck.is_empty():
		return
	var hit := 1.0 - exp(-after * 9.0)
	var from: Transform3D = _wreck["from"]
	var way: Vector2 = (_wreck["way"] as Vector2) * _n(&"WRECK_SHOVED") * hit * view.look.metre
	var ahead := from.basis.z.normalized()
	var side: float = _wreck["side"]
	var tips := _n(&"WRECK_TIPS") * hit + 0.14 * exp(-after * 3.5) * sin(after * 15.0) * hit
	var stands := Transform3D(Basis(Vector3.UP, side * _n(&"WRECK_TURNS") * hit) * Basis(ahead, side * tips) * from.basis, from.origin + Vector3(way.x, 0.7 * tips * view.look.metre * view.look.car_long * view.look.low_bulk * 0.5, way.y))
	(_wreck["mm"] as MultiMesh).set_instance_transform(_wreck["i"], stands)
	_wreck["stands"] = stands
	_bonnet.visible = view.stage.near() > 0.5
	var size := view.stage.props.bulk
	_bonnet.transform = stands * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -_n(&"BONNET_UP") * (hit + 0.25 * exp(-after * 4.0) * sin(after * 18.0))), HINGE) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled_local(BONNET), Vector3(0.0, 0.0, BONNET_LONG * 0.5))
	_bonnet.position += view.stage.figures.facing.z * BONNET_OVER
	_bay.visible = _bonnet.visible
	_bay.transform = stands * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO) * Transform3D(Basis.IDENTITY, HINGE + Vector3(0.0, 0.0, BAY.z * 0.6))
	_bay.position += view.stage.figures.facing.z * BONNET_OVER * 0.9


## How far (0 to 1) the last car has come: faster and faster.
func _last_came() -> float:
	return pow(clampf(1.0 - (_slams - _t) / _n(&"LAST_TAKES"), 0.0, 1.0), 1.4) if _slams < INF else 0.0


func _drive_last() -> void:
	if _last == null:
		return
	var came := _last_came()
	_last.visible = came > 0.0 and view.stage.near() > 0.5
	(_last.material_override as ShaderMaterial).set_shader_parameter(&"bulk", view.stage.props.bulk)
	var after := maxf(0.0, _t - _slams)
	var way := RaidBoardMarks.along(_last_way, PencilShapes.length_of(_last_way) * came)
	var d := (way - RaidBoardMarks.along(_last_way, PencilShapes.length_of(_last_way) * maxf(0.0, came - 0.05))).normalized()
	way -= d * _n(&"LAST_BACK") * (1.0 - exp(-after * 9.0))
	d = d.rotated(LAST_SPINS * (0.35 * smoothstep(0.8, 1.0, came) + 0.65 * (1.0 - exp(-after * 8.0))))
	_last.multimesh.set_instance_transform(0, Transform3D(Basis(Vector3(d.y, 0, -d.x), Vector3.UP, Vector3(d.x, 0, d.y)).scaled(Vector3.ONE * view.look.car_long * view.look.metre), view.stage.props.world(way, 1.4)))
	if came >= 1.0:
		_shake_wreck(after)
	if came > 0.0 and view.stage.near() > 0.5 and _t < FULL:
		var nose := view.stage.props.world(way + d * view.look.car_long * view.look.low_bulk * 0.6)
		view.stage.lamps[&"last"] = Vector4(nose.x, nose.z, _n(&"LAST_REACH") * view.look.metre, _n(&"LAST_LIGHT") * lerpf(1.0, 0.6, smoothstep(0.0, 0.8, after)))
	if came >= 1.0 and not _slammed and _t < FULL:  # after a press it just stands there
		_slammed = true
		var at := view.stage.props.world(_last_way[-1])
		var debris := view.stage.props.debris
		debris.flash(at, _n(&"LAST_FLASH"), view.look.lamp)
		debris.sparks(at, FLUNG * 2, Vector3(d.x, 0.0, d.y))
		debris.dust(at, _n(&"LAST_DUST"))
		debris.glass(at + Vector3.UP * view.look.car_long * view.look.low_bulk * view.look.metre * 0.3, GLASS, Vector3(d.x, 0.0, d.y))
		if not _wreck.is_empty():
			var there: Vector3 = (_wreck["from"] as Transform3D).origin
			debris.glass(there + Vector3.UP * view.look.car_long * view.look.low_bulk * view.look.metre * 0.3, GLASS, Vector3(d.x, 0.0, d.y))
			debris.sparks(there, FLUNG, Vector3(d.x, 0.0, d.y))


## Who stands there sees it come, throws up its arm, and is knocked back against the others.
func stands(units: Dictionary, _delta: float) -> void:
	if _last == null or not units.has(_stuck) or _t >= FULL:
		return
	var came := _last_came()
	if came <= 0.0:
		return
	var q: Dictionary = units[_stuck]
	var spot: Vector2 = view.marks.spots().get(_stuck, q["at"])
	var to := (_last_way[-1] - spot).normalized()
	var after := maxf(0.0, _t - _slams)
	var hit := (1.0 - exp(-after * 12.0)) * lerpf(0.65, 1.0, exp(-after * 1.5))
	var sees := smoothstep(0.1, 0.5, came)
	q["look"] = to
	q["aims"] = true
	q["at"] = spot - to * _n(&"LAST_SHOVES") * (1.0 - exp(-after * 9.0))
	view.marks.crept_to(_stuck, (q["at"] as Vector2) - spot)
	q["pose"] = {"shield": sees, "whole": Vector3(-0.5 * hit, 0.0, 0.15 * hit), "turn": Vector3(-0.15 * sees - 0.3 * hit, 0.3 * hit, 0.0), "hip": Vector3(0.0, -0.08 * sees, -0.08 * hit), "gun": Vector3(-1.1 * hit, 0.4 * sees, 0.0),
		"lead": Vector3(0.08, 0.2, 0.25) * hit, "rear": Vector3(0.1, 0.0, -0.16) * sees, "head": Vector3(-0.2 * hit, 0.0, 0.0)}


## Those one block further are caught as the lights come to them, one after another.
func _catch(now: Dictionary) -> void:
	var so_far := {}
	for u: Dictionary in now["units"]:
		var id := int(u["id"])
		var n := int(u["corner"])
		if not _us.has(u["id"]) or not _corners.has(n):
			continue
		_due[id] = float(_corners[n]) + _n(&"LIGHTS_EACH") * int(so_far.get(n, 0))
		so_far[n] = int(so_far.get(n, 0)) + 1
		view.marks.hits.meet(id, _due[id], view.marks.spots().get(id, view.model.corners[n]))


## The cars of a JAM come behind the lights, to where they hold somebody.
func _follow(at_once: bool) -> void:
	var jam := view.stage.props.jam
	if _kind != "JAM":
		return
	for n: int in _corners:
		if jam.piles.has(n):
			continue
		var pile := jam.pile({"at": n, "area": [n]}, at_once)
		if not at_once:
			var wait := float(_corners[n]) - jam.contact()
			pile["age"] = -wait
			pile["front"] = float(pile["front"]) - wait * view.look.spread_speed
		jam.piles[n] = pile
		_piles.append(n)


## No car of the jam stands in the stall.
func _clear_round_stall() -> void:
	for q: Dictionary in view.stage.props.jam.piles.values():
		var mm := (q["node"] as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var at := mm.get_instance_transform(i).origin / view.look.metre
			if Vector2(at.x, at.z).distance_to(_stall) < _n(&"STALL_ROOM"):
				var was := mm.get_instance_custom_data(i)
				was.a = 1.0
				mm.set_instance_custom_data(i, was)


## A step later: the star stands as long as one of them is held.
func _stays(now: Dictionary) -> void:
	if _t == INF:
		return
	var held := (now["units"] as Array).any(func(u: Dictionary) -> bool: return _us.has(u["id"]) and int(u["hold"]) > 0 and not u["out"])
	_t = FULL
	_front = FULL
	if held:
		for n in _piles:
			if view.stage.props.jam.piles.has(n):
				view.stage.props.jam.piles[n]["dying"] = false
	elif _goes < 0.0:
		_goes = 0.0
		_piles.clear()


## Bulbs and wire along `streets` (star), from house to house.
func _hang(streets: Array) -> void:
	var look := view.look
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var line := PackedVector3Array()
	var line2 := PackedVector2Array()
	var span := _n(&"BULB_SPAN")
	var step := _n(&"BULB_STEP")
	for q: Array in streets:
		if view.model.data["streets"][int(q[0])]["kind"] == "tunnel":
			continue
		var course := view.model.course(int(q[0])).duplicate()
		if q[2]:
			course.reverse()
		var long := PencilShapes.length_of(course)
		var last := Vector3.INF
		var i := 0
		var s := float(q[3])
		while s < long and float(q[1]) + s - float(q[3]) < _n(&"LIGHTS_MOST"):
			var run := s - float(q[3])
			var part := PencilShapes.trim(course, s, minf(s + 1.0, long))
			if part.size() < 2:
				break
			var side := (part[part.size() - 1] - part[0]).normalized().orthogonal()
			var k := run / span
			var across := lerpf(-1.0, 1.0, absf(fposmod(k, 2.0) - 1.0)) * look.road_half * _n(&"BULB_ASIDE")
			var up := _n(&"BULB_HIGH") - _n(&"BULB_SAG") * 4.0 * fposmod(k, 1.0) * (1.0 - fposmod(k, 1.0))
			var p := part[0] + side * across
			var place := Vector3(p.x, up, p.y) * look.metre
			var far := Vector2(float(q[1]) + run, i)
			var first := at.size()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				at.append(place)
				uv.append(corner)
				uv2.append(far)
			idx.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
			if last != Vector3.INF:  # a flat band, that is seen from everywhere above it
				var thick := Vector3(0.0, _n(&"WIRE_WIDE") * look.metre, 0.0)
				line.append_array([last, place, place + thick, last, place + thick, last + thick])
				for corner in 6:
					line2.append(far)
			last = place
			i += 1
			s += step
	if at.is_empty():
		return
	_lights = Node3D.new()
	_lights.name = "MarketLights"
	for wire: bool in [true, false]:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = line if wire else at
		a[Mesh.ARRAY_TEX_UV2] = line2 if wire else uv2
		if not wire:
			a[Mesh.ARRAY_TEX_UV] = uv
			a[Mesh.ARRAY_INDEX] = idx
		if (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			continue
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mat := ShaderMaterial.new()
		mat.shader = BULBS
		mat.render_priority = RaidBoardProps.ORDER + (1 if wire else 2)
		mat.set_shader_parameter(&"wire", 1.0 if wire else 0.0)
		mat.set_shader_parameter(&"tone", look.lamp)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mat
		node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
		node.set_meta(&"wire", wire)
		_lights.add_child(node)
		_mats.append(mat)
	view.stage.add_to_city(_lights)


## The bulbs as they are now: from high up fewer and larger.
func _light() -> void:
	if _lights == null:
		return
	var px := maxf(view.stage.px(1.0), 0.0001)
	var every := 1.0
	while _n(&"BULB_STEP") * px * every < _n(&"BULB_APART") and every < 16.0:
		every *= 2.0
	var near := view.stage.near()
	var feet := Vector4.ZERO
	if near > 0.5 and _stuck >= 0 and _t < FULL and view.stage.figures._states.has(_stuck):
		var at := view.stage.props.world(view.stage.figures._states[_stuck]["at"])
		feet = Vector4(at.x, at.y, at.z, view.look.body_high * view.stage.bulk * view.look.metre)
	for mat in _mats:
		mat.set_shader_parameter(&"clear_of", feet)
		mat.set_shader_parameter(&"front", _front)
		mat.set_shader_parameter(&"every", every)
		mat.set_shader_parameter(&"size", maxf(_n(&"BULB_BIG"), _n(&"BULB_LEAST") * view.stage.size.y / 1080.0 / px) * view.look.metre)
		mat.set_shader_parameter(&"over", lerpf(_n(&"BULB_OVER"), 0.0, near))
		mat.set_shader_parameter(&"gone", clampf(_goes / _n(&"LIGHTS_GO"), 0.0, 1.0) if _goes >= 0.0 else 0.0)
	var out := clampf(_goes / _n(&"LIGHTS_GO"), 0.0, 1.0) if _goes >= 0.0 else 0.0
	if _crowd != null:
		_crowd.show_at(_front, 0.0 if Settings.reduce_motion else minf(_t, FULL), out, near)
	for booth in _booths:
		booth.visible = near > 0.5 and _front >= float(booth.get_meta(&"far")) and out < 0.5
	for node in _lights.get_children():
		if node.get_meta(&"wire"):
			(node as Node3D).visible = near > 0.5


func facts() -> Dictionary:
	if _t >= FULL or _corners.is_empty():
		return {}
	return {"settled": (_slams if _last != null else _lights_there() + _n(&"LIGHTS_REST")) - _t}


## When the lights have reached the last of them.
func _lights_there() -> float:
	var last := 0.0
	for id: int in _due:
		last = maxf(last, _due[id])
	return last


func advance(delta: float) -> void:
	if _t == INF:
		return
	if view.at_event() and _stall != Vector2.INF:  # its bulbs shine on the street that is jammed before it
		var at := view.stage.props.world(_stall)
		view.stage.lamps[&"stall"] = Vector4(at.x, at.z, _n(&"STALL_REACH") * view.look.metre, _n(&"STALL_LIGHT") * smoothstep(0.5, 1.0, view.stage.near()) * smoothstep(0.0, 0.4, _t - _starts))
	elif view.stage.near() <= 0.01:
		view.stage.lamps.erase(&"stall")
		view.stage.lamps.erase(&"last")
	_drive_last()
	if _t < FULL:
		_t += delta
		_front = (_t - _starts) * _speed if _t > _starts else -1.0
		for n: int in _corners:
			if _t >= float(_corners[n]) and not _flung.has(n):
				_flung[n] = true
				var at := view.model.corners[n]
				var there := Vector3(at.x, 0.0, at.y) * view.look.metre
				if _kind == "FOAM":
					view.stage.props.debris.throw(there, FLUNG, "FOAM")
				else:
					view.stage.props.debris.sparks(there, FLUNG, Vector3.ZERO)
	if _goes >= 0.0:
		_goes += delta
		if _goes > _n(&"LIGHTS_GO"):
			_clear()
			return
	_light()


## All of it has happened: the lights are at the ends of their streets, the cars stand.
func finishes() -> void:
	if _t >= FULL:
		return
	_t = FULL
	_front = FULL
	for n in _piles:
		if view.stage.props.jam.piles.has(n):
			view.stage.props.jam.piles[n]["age"] = RaidBoardProps.ALL
			view.stage.props.jam.piles[n]["front"] = RaidBoardProps.ALL
	_light()
