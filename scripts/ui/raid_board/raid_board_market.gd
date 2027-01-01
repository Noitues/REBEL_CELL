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
## How far its cloth hangs down while it is shut (radians).
const SHUT := 1.35
## It stands on its feet until the market has it: what a jam does to a machine by itself, that a car strikes, is not for this one.
const UPRIGHT := {"hip": Vector3.ZERO, "turn": Vector3.ZERO, "whole": Vector3.ZERO, "head": Vector3.ZERO, "lead": Vector3.ZERO, "rear": Vector3.ZERO, "gun": Vector3.ZERO, "shield": 0.0,
	"away": 0.0, "lean": 0.0, "tip": 0.0, "slide": 0.0, "retreat": 0.0, "neck": 0.0, "feet": 0.0, "loose": 0.0, "shake": 0.0, "face": 0.0}
## The bulbs under its awning.
const HUNG := 8
const HUNG_BIG := 0.1
const FLUNG := 14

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
var _mats: Array[ShaderMaterial] = []
var _goes := -1.0  # seconds the star is going out; less than 0: it is not
var _piles: Array[int] = []  # corners with cars of ours
var _mesh: ArrayMesh
var _cloth: ArrayMesh
var _stuck := -1  # who stands nearest to the stall
var _hides := -1  # the corner whose signs are not seen
var _slams := INF  # when the strings snap tight round it
var _slammed := false
var _bazaar: RaidBoardBazaar  # what springs open round it
var _awning: MeshInstance3D  # of the stall: down until it springs open
var _dims := -1.0  # seconds the lights round it are going out; less than 0: they are not
var _comes := 0.0  # seconds it has marched towards where it is caught


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_clear()


func _clear() -> void:
	if _lights != null:
		_lights.queue_free()
	_lights = null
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
	_end_bazaar()
	_dims = -1.0
	_comes = 0.0
	view.stage.lamps.erase(&"stall")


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
			_cloth = _build_cloth()
		node.mesh = _mesh
		_awning = MeshInstance3D.new()
		_awning.mesh = _cloth
		_awning.material_override = node.material_override
		_awning.position = Vector3(0.0, STALL.y, -STALL.z * 0.6)
		node.add_child(_awning)
		(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", _n(&"STALL_WEAR"))
		(node.material_override as ShaderMaterial).set_shader_parameter(&"blink", 0.0)


func _build() -> ArrayMesh:
	var look := view.look
	var parts := RaidBoardParts.new(1.0)
	var wood := look.rust.lerp(look.pavement, 0.25)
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
	var warm := look.lamp
	warm.a = RaidBoardParts.LAMP
	for i in HUNG:
		var s := (i + 0.5) / HUNG
		parts.box(Vector3(lerpf(-w, w, s), STALL.y - 0.5 - 0.12 * sin(PI * s), STALL.z * 0.74), Vector3.ONE * HUNG_BIG, warm, Vector3(0.6, 0.7, 0))
	return parts.commit()


## Its striped cloth, that hangs on its back edge.
func _build_cloth() -> ArrayMesh:
	var parts := RaidBoardParts.new(1.0)
	var cloth: Array[Color] = [Palette.STICKER_DIE_CUT, view.look.rust.lightened(0.12)]
	var wide := STALL.x * 1.08 / STRIPES
	for i in STRIPES:
		var x := (i - (STRIPES - 1) * 0.5) * wide
		parts.box(Vector3(x, 0.1, STALL.z * 0.6), Vector3(wide, 0.07, STALL.z * 1.5), cloth[i % 2], Vector3(0.32, 0, 0))
		parts.box(Vector3(x, -0.26, STALL.z * 1.31), Vector3(wide, 0.24, 0.05), cloth[i % 2])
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


## "ahead": the stall and who is stuck nearest to it, or will be.
func points(what: String) -> PackedVector2Array:
	if what == "caught" and _bazaar != null:
		return _held_by()
	if what != "ahead" or _t == INF and of(view.marks.coming()).is_empty():
		return PackedVector2Array()
	if _t == INF:
		_know_who()
	return _both() if view.marks.spots().has(_stuck) else PackedVector2Array()


## The stall and who it has, whole: as city points that lie behind what stands there and beside it.
func _both() -> PackedVector2Array:
	var facing := view.stage.figures.facing
	var right := Vector2(facing.x.x, facing.x.z).normalized()
	var near := Vector2(facing.z.x, facing.z.z).normalized()
	var spot := _spot()
	var behind := 1.0 / tan(deg_to_rad(view.look.low_pitch))
	var tall := view.look.body_high * view.look.low_bulk
	var stall := STALL * view.look.wall_high * view.look.low_bulk
	return PackedVector2Array([_stall - right * stall.x * 0.5, _stall + right * stall.x * 0.5, _stall - near * stall.y * behind, _stall + near * (stall.z + _n(&"LOOP_BELOW")),
		spot - right * tall * 0.4, spot + right * tall * 0.4, spot - near * tall * 1.1 * behind])


## Who is caught, whole, and the cart that pulls.
func _held_by() -> PackedVector2Array:
	var near := Vector2(view.stage.figures.facing.z.x, view.stage.figures.facing.z.z).normalized()
	var up := view.look.body_high * view.look.low_bulk / tan(deg_to_rad(view.look.low_pitch))
	return PackedVector2Array([_spot(), _spot() - near * up * _n(&"LOOP_HEAD"), _bazaar.puller() + _bazaar.sides[0] * _n(&"LOOP_CART")])


## They stand aslant in the picture, and so does the line round them.
func loop_leans() -> bool:
	return _stuck >= 0 and _t < INF and _bazaar == null


## The name is on who is caught, not on the stall.
func named_over(combo: Dictionary) -> Vector2:
	return _spot() if combo["word"] == WORD and view.marks.spots().has(_stuck) else Vector2.INF


func loop_round(combo: Dictionary) -> PackedVector2Array:
	return _loop.duplicate() if combo["word"] == WORD else PackedVector2Array()


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_dress(now)
	var c := of(now)
	if c.is_empty():
		_stays(now)
		return
	var came := _comes
	_clear()
	_comes = came
	var n := int(c["corner"])
	var e := stall_of(view.model, now, n)
	if e < 0:
		return
	_us = c["us"]
	_hides = n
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
	_t = 0.0
	_find_stuck(now)
	_loop = PackedVector2Array([_stall.lerp(_spot(), _n(&"LOOP_SHORT")), _spot()]) if _stuck >= 0 else looks("victim", now)
	var at_once := jump or before.is_empty() or Settings.reduce_motion or not view.at_event()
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
		_raise()
	_follow(at_once)
	_front = FULL if at_once else -1.0
	_clear_round_stall()
	_light()


## Who that is held stands nearest to the stall, of two as near the lower id.
func _find_stuck(now: Dictionary) -> void:
	_stuck = -1
	var least := INF
	for u: Dictionary in now["units"]:
		var id := int(u["id"])
		if int(u["hold"]) <= 0 or u["out"] or not view.marks.spots().has(id):
			continue
		var at: Vector2 = view.marks.spots()[id] if _t < INF else view.model.corners[int(u["corner"])]
		var far := at.distance_to(_stall)
		if far < least - 0.01 or (absf(far - least) <= 0.01 and id < _stuck):
			least = far
			_stuck = id


## The carts and strings that will come for it, folded away yet.
func _raise() -> void:
	if _stuck < 0:
		return
	var facing := view.stage.figures.facing
	_bazaar = RaidBoardBazaar.new()
	_bazaar.raise(view.look, view.marks.spots()[_stuck], _stall, view.look.body_high * view.stage.figures.bulk, Vector2(facing.x.x, facing.x.z).normalized(), Vector2(facing.z.x, facing.z.z).normalized())
	view.stage.add_to_city(_bazaar)
	_slams = _starts + _bazaar.snaps()
	_loop = _held_by()


## Who stands nearest marches up the road before the trap goes off, in sight of the dark stall; then the market has it.
func stands(units: Dictionary, delta: float) -> void:
	if Settings.reduce_motion or not view.at_event():
		return
	if _t == INF and _is_due():
		_know_who()
	if not units.has(_stuck) or _t >= FULL and _t < INF or _t == INF and not _is_due():
		return
	_comes += delta
	view.stage.figures.knocks.erase(_stuck)  # no car strikes it: the market does
	if _t == INF or _t < _starts:
		_marches(units[_stuck])
	elif _bazaar != null:
		_struggles(units[_stuck])


## The stall and who it will have, before the frame is on the board.
func _know_who() -> void:
	var due := view.marks.coming()
	var e := stall_of(view.model, due, int(of(due)["corner"]))
	if e >= 0:
		_stall = view.model.middle(e)[0]
		_find_stuck(due)


## Where in the street who is stuck will stand: until the camera is down its place is still the one it has on the map.
func _spot() -> Vector2:
	if _t < INF:
		return view.marks.spots()[_stuck]
	return view.model.corners[int(RaidBoardRams.unit_of(view.marks.coming(), _stuck)["corner"])]


## Whether the camera is at one that has not gone off yet.
func _is_due() -> bool:
	return view.at_event() and not Settings.reduce_motion and not of(view.marks.coming()).is_empty()


## So far it is still from where it is caught, and looks about, its rifle down.
func _marches(q: Dictionary) -> void:
	var left := 1.0 - clampf(_comes / _n(&"MARCH_TAKES"), 0.0, 1.0)
	q["at"] = (q["at"] as Vector2) - (q["look"] as Vector2) * _n(&"MARCH_FROM") * left
	q["pose"] = UPRIGHT.merged({"gun": Vector3(0.35, 0.0, 0.0), "head": Vector3(0.0, sin(_comes * 5.0) * 0.6, 0.0)}, true)


## It turns to the cart that rolls at it, its rifle up; the cable winds itself round its leg and is tight; then the leg is pulled from under it and it is
## down on a knee, its body the other way.
func _struggles(q: Dictionary) -> void:
	var since := _t - _starts
	var right := view.stage.figures.facing.x
	var pull := _bazaar.puller() - (q["at"] as Vector2)
	var side := signf(Vector2(right.x, right.z).dot(pull))
	var tight := smoothstep(-0.05, 0.05, _t - _slams)
	var down := _bazaar.pulled(since)
	var sees := smoothstep(0.0, 0.15, since) * (1.0 - tight)
	q["at"] = (q["at"] as Vector2) + pull.normalized() * _n(&"YANK_SHOVES") * down
	q["look"] = Vector2(view.stage.figures.facing.z.x, view.stage.figures.facing.z.z).normalized()  # we see what it is tied by
	q["aims"] = true
	var yanked := since - _bazaar.yanks()
	q["white"] = yanked >= 0.0 and yanked < view.look.hit_hold
	var tied := Vector3(_n(&"LEG_OUT") * down + 0.05 * tight, 0.04 * down, 0.12 * down)
	var other := Vector3(0.02, 0.0, -_n(&"LEG_BACK") * down)
	var leads := int(view.stage.figures._states[_stuck]["lead"]) == int(side > 0.0) if view.stage.figures._states.has(_stuck) else true
	var strains := down * sin(yanked * 9.0) * exp(-maxf(0.0, yanked) * 1.5)
	q["pose"] = UPRIGHT.merged({"gun": Vector3(-0.45 * sees - 0.3 * tight, 0.0, 0.0), "head": Vector3(0.35 * tight * (1.0 - down) - 0.2 * down, 0.5 * side * sees + 0.45 * side * tight, 0.0),
		"turn": Vector3(0.12 * tight, 0.0, side * (_n(&"KNEE_TIPS") * down + 0.06 * strains) - side * 0.08 * tight * (1.0 - down)), "hip": Vector3(side * 0.08 * down, -_n(&"KNEE_LOW") * down - 0.03 * tight, 0.0),
		"stands": tight, "lead": tied if leads else other, "rear": other if leads else tied}, true)
	var leg := int(side > 0.0)
	_bazaar.ties(view.stage.figures.ankle(_stuck, leg), view.stage.figures.joint(_stuck, "shin%d" % leg), view.stage.figures.ankle(_stuck, 1 - leg), view.stage.figures.joint(_stuck, "shin%d" % (1 - leg)))


## The stall is dark and shut until its strings set off; then its cloth springs open.
func _open_stall() -> void:
	if not is_instance_valid(_awning):
		return
	var since := FULL
	if _t < INF:
		since = _t - _starts if _t < FULL else FULL
	elif _is_due():
		since = -1.0
	_awning.rotation.x = lerpf(SHUT, 0.0, RaidBoardBazaar.sprung(since / _n(&"STAND_TAKES")))
	var mat := _awning.material_override as ShaderMaterial
	mat.set_shader_parameter(&"dark", 0.0 if since > 0.0 else 1.0)
	mat.set_shader_parameter(&"dim", 1.0 if since > 0.0 else _n(&"STALL_DARK"))
	mat.set_shader_parameter(&"flash", 1.0 if since > 0.0 and since < view.look.hit_hold else 0.0)


## The lights round it go out, one by one.
func cue(q: Dictionary) -> void:
	if q["what"] == "market_out" and _bazaar != null and _dims < 0.0:
		_dims = 0.0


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


## No car of the jam stands in the stall, or where its stands will, or drives through them to its place.
func _clear_round_stall() -> void:
	for q: Dictionary in view.stage.props.jam.piles.values():
		var mm := (q["node"] as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var at: Vector2 = q["spots"][i][0]
			var from := at - (q["spots"][i][1] as Vector2) * _n(&"CAR_COMES") if _bazaar != null else at
			if _far_from(_stall, from, at) < _n(&"STALL_ROOM") or _bazaar != null and _far_from(view.marks.spots()[_stuck], from, at) < _n(&"BAZAAR_ROOM"):
				var was := mm.get_instance_custom_data(i)
				was.a = 1.0
				mm.set_instance_custom_data(i, was)


static func _far_from(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## A step later: the star stands as long as one of them is held.
func _stays(now: Dictionary) -> void:
	if _t == INF:
		return
	var held := (now["units"] as Array).any(func(u: Dictionary) -> bool: return _us.has(u["id"]) and int(u["hold"]) > 0 and not u["out"])
	_t = FULL
	_front = FULL
	_end_bazaar()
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
	var line_uv := PackedVector2Array()
	var line_way := PackedVector3Array()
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
			if last != Vector3.INF:
				var along := (place - last).normalized()
				for k6: int in [0, 1, 2, 0, 2, 3]:  # a band that turns to us
					line.append(last if k6 < 2 else place)
					line_way.append(along)
					line_uv.append(Vector2(-1.0 if k6 == 0 or k6 == 3 else 1.0, 0.0))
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
		a[Mesh.ARRAY_TEX_UV] = line_uv if wire else uv
		if wire:
			a[Mesh.ARRAY_NORMAL] = line_way
		else:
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
		mat.set_shader_parameter(&"faint", _n(&"BULB_FAINT") if _bazaar != null else 0.0)
		mat.set_shader_parameter(&"every", every)
		mat.set_shader_parameter(&"size", maxf(_n(&"BULB_BIG"), _n(&"BULB_LEAST") * view.stage.size.y / 1080.0 / px) * view.look.metre)
		mat.set_shader_parameter(&"over", lerpf(_n(&"BULB_OVER"), 0.0, near))
		mat.set_shader_parameter(&"gone", clampf(_goes / _n(&"LIGHTS_GO"), 0.0, 1.0) if _goes >= 0.0 else 0.0)
	for node in _lights.get_children():
		if node.get_meta(&"wire"):
			(node as Node3D).visible = near > 0.5


func facts() -> Dictionary:
	if _t >= FULL or _corners.is_empty():
		return {}
	return {"settled": (_starts + _bazaar.yanks() if _bazaar != null else _lights_there() + _n(&"LIGHTS_REST")) - _t}


## When the lights have reached the last of them.
func _lights_there() -> float:
	var last := 0.0
	for id: int in _due:
		last = maxf(last, _due[id])
	return last


func advance(delta: float) -> void:
	_open_stall()
	if _t == INF:
		return
	if view.at_event() and _stall != Vector2.INF:  # its bulbs shine on the street that is jammed before it
		var at := view.stage.props.world(_stall)
		view.stage.lamps[&"stall"] = Vector4(at.x, at.z, _n(&"STALL_REACH") * view.look.metre, _n(&"STALL_LIGHT") * smoothstep(0.5, 1.0, view.stage.near()) * smoothstep(0.0, 0.4, _t - _starts))
	elif view.stage.near() <= 0.01:
		view.stage.lamps.erase(&"stall")
		_end_bazaar()
	if _t < FULL:
		_t += delta
		_play(delta)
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


## The strings and stands as they are now, and what each throws up.
func _play(delta: float) -> void:
	if _bazaar == null:
		return
	if _dims >= 0.0:
		_dims += delta
	var gone := clampf(_dims / _n(&"BAZAAR_GOES"), 0.0, 1.0)
	var since := _t - _starts
	if since >= _bazaar.opens(0) and view.stage.near() > 0.3:  # the cart rolls over the old light, that would stand before it
		view.stage.props.unseen = _hides
	_bazaar.play(since if view.stage.near() > 0.3 else 0.0, gone)
	var spot: Vector2 = view.marks.spots()[_stuck]
	for i in _bazaar.sides.size():
		if since >= _bazaar.opens(i) and since - delta < _bazaar.opens(i):
			view.stage.props.debris.dust(view.stage.props.world(spot + _bazaar.sides[i] * _n(&"BAZAAR_ROUND")), _n(&"STAND_DUST"))
	var there := view.stage.props.world(spot)
	view.stage.lamps[&"bazaar"] = Vector4(there.x, there.z, _n(&"BAZAAR_REACH") * view.look.metre, _n(&"BAZAAR_LIGHT") * smoothstep(0.0, 0.3, since) * (1.0 - gone))
	var facing := view.stage.figures.facing
	var before := there + facing.z * _n(&"BAZAAR_BEFORE") * view.look.metre  # the stands light it from below and before
	view.stage.figures.glow_at = Vector4(before.x, before.y, before.z, _n(&"BAZAAR_REACH") * view.look.metre)
	view.stage.figures.glow_color = view.look.lamp * _n(&"BAZAAR_GLOW") * smoothstep(0.0, 0.3, since) * (1.0 - gone)
	if _t >= _slams and not _slammed:
		_slammed = true
		view.stage.strike(spot, _n(&"SNAP_REACH"), Palette.CELL_PINK, _n(&"SNAP_LIGHT"))
	if since >= _bazaar.yanks() and since - delta < _bazaar.yanks():
		var leg := view.stage.figures.ankle(_stuck, int(Vector2(facing.x.x, facing.x.z).dot(_bazaar.puller() - spot) > 0.0))
		var way := _bazaar.puller() - spot
		view.stage.props.debris.flash(leg, 0.7, view.look.impact)
		view.stage.props.debris.sparks(leg, FLUNG, Vector3(way.x, 0.0, way.y), 0.7)
		view.stage.figures.hit(_stuck, leg, Vector3(way.x, 0.0, way.y), 0.45, false)


## All of it has happened: the lights are at the ends of their streets, the cars stand.
func finishes() -> void:
	if _t >= FULL:
		return
	_t = FULL
	_front = FULL
	_end_bazaar()
	for n in _piles:
		if view.stage.props.jam.piles.has(n):
			view.stage.props.jam.piles[n]["age"] = RaidBoardProps.ALL
			view.stage.props.jam.piles[n]["front"] = RaidBoardProps.ALL
	_light()


## The stands are away: on the map there is only the star of lights.
func _end_bazaar() -> void:
	if _bazaar != null:
		_bazaar.queue_free()
		view.stage.figures.glow_at = Vector4.ZERO
		view.stage.props.unseen = -1
	_bazaar = null
	view.stage.lamps.erase(&"bazaar")
