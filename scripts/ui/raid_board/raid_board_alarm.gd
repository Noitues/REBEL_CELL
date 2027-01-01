class_name RaidBoardAlarm
extends RaidBoardPart
## FALSE ALARM from close, the first time it is burned in a raid (docs/storyboards/raid/false_alarm.md): our siren goes off in the street behind a group, its
## red beam turns over the wet road and over them, from the rear to the front: whom it touches is red and turns to it. The one in front walks on alone
## until it is touched too and its own shadow jumps ahead of it, then it stops, turns and runs into the one behind. They run back into the light and the
## street is empty; on the map the sign of everybody it fooled flips over. After that the map alone tells it (RaidBoardAsh). View only.

const WORD := &"FALSE ALARM"
const TROOPER := "TROOPER"
## Those behind the first one stand so far from it along the street, and aside (own heights).
const BEHIND: Array[Vector2] = [Vector2(1.75, 0.34), Vector2(2.75, -0.42), Vector2(3.6, 0.26)]
## The siren: how high it stands (own heights of the troopers), and its light on it.
const LAMP_AT := 0.86
## Its beam: how wide at its end (share of its length), how high over the road; it touches one so far (radians) before its middle is there, and begins so far
## before the last of them.
const SPREAD := 0.24
## Across it (-1 to 1): how strong it is there. A clean edge, not a line.
const ACROSS: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(-0.8, 0.7), Vector2(-0.35, 1.0), Vector2(0.35, 1.0), Vector2(0.8, 0.7), Vector2(1.0, 0.0)]
const OVER_ROAD := 0.5
const TOUCHES := 0.14
const BEGINS := 0.75
## One it has passed no more than so many seconds ago still turns to it then.
const MISSES := 0.35
## The rain in it: so many drops, this long and thick (own heights), in so many pictures that take turns so often a second.
const DROPS := 70
const DROP := Vector2(0.34, 0.011)
const RAINS := 3
const RAIN_FAST := 14.0
## How one runs from it, and stands as it has run into another.
const FLEES := {"turn": Vector3(0.34, 0.0, 0.0), "gun": Vector3(-0.3, 0.2, 0.0)}
## How one throws up an arm as the light is on it, before it turns.
const STARTS := {"turn": Vector3(-0.25, 0.2, 0.0), "head": Vector3(-0.15, 0.5, 0.0), "gun": Vector3(0.35, 0.0, 0.0), "hip": Vector3(0.0, -0.05, 0.0), "free": 1.0, "hand": Vector3(0.42, 1.5, 0.3)}
const HITS := {"turn": Vector3(-0.4, 0.0, 0.12), "hip": Vector3(0.0, -0.04, -0.16), "gun": Vector3(-0.8, 0.5, 0.0), "head": Vector3(-0.3, 0.0, 0.0)}

var siren := MeshInstance3D.new()
var beam := Node3D.new()  # on the road, and the rain in it
var shade := RaidBoardArcs.new()
var _run: Dictionary = {}  # {us: ids, the one in front first, way: city points from there back up the street, siren: city point}
var _t := -1.0  # seconds since it went off, less than 0 before
var _hit := false
var _over := false
var _road: MeshInstance3D
var _air: Array[MeshInstance3D] = []  # the light in the air, to both sides
var _rain: Array[MeshInstance3D] = []
var _fooled: Array[int] = []  # everybody it sends back, the nearest to the site first
var _told := INF  # seconds since the map is back


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if is_instance_valid(siren) and siren.get_parent() == null:  # no city was built: they never got there; one by one, for a typed loop fails on what is freed
		siren.free()
	if is_instance_valid(beam) and beam.get_parent() == null:
		beam.free()
	if is_instance_valid(shade) and shade.get_parent() == null:
		shade.free()


func built(stage: RaidBoardStage) -> void:
	if siren.get_parent() != null:
		return
	var high := _high() * view.look.metre
	siren.mesh = _siren()
	siren.material_override = RaidBoardParts.skin(high, RaidBoardProps.ORDER, true)
	_road = _lit_mesh(_beam(), RaidBoardFigures.ORDER - 1)  # whoever walks there stands before it
	for i in RAINS:
		_rain.append(_lit_mesh(_drops(i), RaidBoardFigures.ORDER + 2))
	for i in 2:
		var air := _lit_mesh(RaidBoardTorches.beam(), RaidBoardFigures.ORDER + 1)
		air.top_level = true
		_air.append(air)
	for node: Node3D in [siren, beam, shade]:
		stage.add_to_city(node)
	siren.visible = false
	beam.visible = false


## A light of mesh `mesh`, with the beam.
func _lit_mesh(mesh: Mesh, order: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := RaidBoardGlare.light(0)
	mat.render_priority = order
	node.material_override = mat
	beam.add_child(node)
	return node


func opening(_model: RaidBoardModel) -> void:
	_clear()
	_told = INF


func leave(phase: StringName) -> void:
	if phase == EVENT:
		_over = not _run.is_empty()


func finishes() -> void:
	_over = not _run.is_empty()
	_unflip()


func _clear() -> void:
	_run = {}
	_t = -1.0
	_hit = false
	_over = false
	siren.visible = false
	beam.visible = false
	shade.clear()


func _n(name: StringName) -> float:
	return view.look.number(name)


func _high() -> float:
	return view.look.body_high * view.look.low_bulk


## The group of those a FALSE ALARM sends back between frames `before` and `now` that is seen from close: a trooper with the most of them right behind it
## (within two crossings of the way it came), it first; empty when none has anybody behind it.
static func group(before: Dictionary, now: Dictionary) -> Array[int]:
	var turned: Array[Dictionary] = []
	for u: Dictionary in now["units"]:
		var was := RaidBoardRams.unit_of(before, int(u["id"]))
		if not was.is_empty() and int(u["back"]) > int(was["back"]) and not u["out"] and int(u["corner"]) >= 0 and u["kind"] == TROOPER:
			turned.append(u)
	turned.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var best: Array[int] = []
	for first in turned:
		var back: Array = first.get("way_back", [])
		if back.is_empty():
			continue
		var us: Array[int] = [int(first["id"])]
		for n: int in [int(first["corner"])] + back.slice(0, 2):
			for u in turned:
				if int(u["corner"]) == n and not us.has(int(u["id"])) and us.size() <= BEHIND.size():
					us.append(int(u["id"]))
		if us.size() > maxi(1, best.size()):
			best = us
	return best


## Everybody a FALSE ALARM sends back between frames `before` and `now`, the nearest to the site they come for first.
static func fooled(m: RaidBoardModel, before: Dictionary, now: Dictionary) -> Array[int]:
	var goal := m.corners[int(m.data["targets"][0]["corner"])]
	var far := {}
	for u: Dictionary in now["units"]:
		var was := RaidBoardRams.unit_of(before, int(u["id"]))
		if not was.is_empty() and int(u["back"]) > int(was["back"]) and not u["out"] and int(u["corner"]) >= 0:
			far[int(u["id"])] = m.corners[int(u["corner"])].distance_to(goal)
	var out: Array[int] = []
	out.assign(far.keys())
	out.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b] if far[a] != far[b] else a < b)
	return out


func _plan(before: Dictionary, now: Dictionary) -> Dictionary:
	if before.is_empty() or now.get("did", "") != "burned" or String(view.what().get("name", "")) != WORD:
		return {}
	var us := group(before, now)
	if us.is_empty():
		return {}
	var first := RaidBoardRams.unit_of(now, us[0])
	var way := view.model.path([int(first["corner"])] + (first["way_back"] as Array))
	var far := _high() * _n(&"ALARM_FAR")
	var on := RaidBoardMarks.along(way, far)
	var heads := (on - RaidBoardMarks.along(way, far - 6.0)).normalized()
	var right := Vector2(-heads.y, heads.x)
	var ahead := (way[0] - RaidBoardMarks.along(way, _high() * 2.0)).normalized()
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn + _aside(ahead))
	if right.dot(Vector2(cos(yaw), -sin(yaw))) < 0.0:  # across the street from us, so that it hides none of them
		right = -right
	var out := {"us": us, "way": way, "siren": on + right * view.look.road_half * _n(&"ALARM_KERB")}
	out.merge(sweep(us.size(), ahead, out["siren"], func(i: int) -> Vector2: return _place(way, i) + (ahead * _n(&"ALARM_PACE") if i == 0 else Vector2.ZERO), TAU * _n(&"ALARM_ROUNDS"), _n(&"ALARM_APART")))
	return out


## How the beam of a siren at `from` goes round over `n` of them that walk along `ahead`, the `i`-th at place.call(i), by `fast` radians a second: {from: where it points at first
## (radians from ahead), turns: 1 or -1, touched: when it reaches each}. From the rear to the front, no two sooner than `apart` seconds after each other, the one in front last.
static func sweep(n: int, ahead: Vector2, from: Vector2, place: Callable, fast: float, apart: float) -> Dictionary:
	var at: Array[float] = []
	for i in n:
		at.append(ahead.angle_to((place.call(i) as Vector2) - from))
	var best := {}
	for turns: float in [1.0, -1.0]:
		var touched: Array[float] = []
		touched.resize(n)
		var last := 0.0
		for i in range(n - 1, -1, -1):
			var on := (BEGINS - TOUCHES + fposmod(turns * (at[i] - at[n - 1]) + 0.01, PI) - 0.01) / fast
			while i < n - 1 and on < last - MISSES:  # it has two ends: the next one that comes round
				on += PI / fast
			last = maxf(on, last + apart)
			touched[i] = last
		if best.is_empty() or touched[0] < float(best["touched"][0]):
			best = {"from": at[n - 1] - turns * BEGINS, "turns": turns, "touched": touched}
	return best


## The way (city, 1 long) the one in front walks.
func _ahead() -> Vector2:
	var way: PackedVector2Array = _run["way"]
	return (way[0] - RaidBoardMarks.along(way, _high() * 2.0)).normalized()


## The frame is on the board: it goes off.
func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	if not jump and _t < 0.0 and not _over and not _run.is_empty():
		_t = 0.0
		_fooled = fooled(view.model, before, now)
		_told = 0.0


## What it shows, planned as the camera goes down.
func _seen() -> Dictionary:
	if _run.is_empty() and not _over:
		_run = _plan(view.marks.frame(), view.marks.coming())
		if not _run.is_empty():
			view.sink_before((_run["way"] as PackedVector2Array)[0], 0.0)
	return _run


func takes(what: StringName) -> bool:
	return what == STIRS and _t >= 0.0 and not _over


## "fooled": our siren, those it fools and the road before them.
func points(what: String) -> PackedVector2Array:
	if what != "fooled":
		return PackedVector2Array()
	if _seen().is_empty():
		return PackedVector2Array()
	var ahead := _ahead()
	var out := PackedVector2Array([(_run["siren"] as Vector2) - ahead * _high() * LAMP_AT])
	for i in (_run["us"] as Array).size():
		out.append(_stand(i))
	out.append(_stand(0) + ahead * _high() * _n(&"ALARM_BEFORE"))
	return out


## They come at us, a little from one side.
func behind() -> float:
	if _seen().is_empty() or _over:
		return INF
	return _aside(_ahead())


## How far (degrees) the camera turns for those who walk along `ahead`.
func _aside(ahead: Vector2) -> float:
	var turn := _turn_of(-ahead)
	var aside := _n(&"ALARM_ASIDE")
	return wrapf(turn + (aside if absf(wrapf(turn + aside, -180.0, 180.0)) < absf(wrapf(turn - aside, -180.0, 180.0)) else -aside), -180.0, 180.0)


func _turn_of(way: Vector2) -> float:
	return wrapf(rad_to_deg(atan2(-way.y, way.x)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)


## Where the `i`-th of them stands as it goes off (city metres).
func _stand(i: int) -> Vector2:
	return _place(_run["way"], i)


func _place(way: PackedVector2Array, i: int) -> Vector2:
	var high := _high()
	var place := Vector2(0.0, 0.0) if i == 0 else BEHIND[i - 1]
	var d := high * (_n(&"ALARM_WALKS") + place.x)
	var heads := (RaidBoardMarks.along(way, d + 4.0) - RaidBoardMarks.along(way, maxf(0.0, d - 4.0))).normalized()
	return RaidBoardMarks.along(way, d) + heads.orthogonal() * place.y * high


func stands(units: Dictionary, delta: float) -> void:
	if _run.is_empty() or view.stage.near() < 0.01:
		return
	var near := smoothstep(0.3, 0.9, view.stage.near()) if _over else 1.0
	var ahead := _ahead()
	var high := _high()
	var us: Array = _run["us"]
	var t := maxf(0.0, _t)
	for id: int in units:  # nobody else walks through it
		if not us.has(id) and (units[id]["at"] as Vector2).distance_to(_stand(0)) < high * _n(&"ALARM_ROOM"):
			units[id]["at"] = (_run["siren"] as Vector2) - ahead * high * _n(&"ALARM_ROOM")
	for i in us.size():
		if not units.has(us[i]):
			continue
		var q: Dictionary = units[us[i]]
		var at := _stand(i)
		q["look"] = ahead
		q["aims"] = false
		q["tint"] = (q["tint"] as Color).darkened(_n(&"ALARM_DIMS")) if q.has("tint") else view.look.enemy.darkened(_n(&"ALARM_DIMS"))
		var turns := touched(i) + _n(&"ALARM_THINKS" if i == 0 else &"ALARM_STARTS")
		q["pose"] = {}  # it stands on both feet
		_paint(q, us[i], t, touched(i))
		var goes := _meets() + (0.12 if i == 0 else 0.0)
		if i > 0:
			goes = _meets() + _n(&"ALARM_GOES") - _n(&"ALARM_APART") * i
		if i == 0:
			var walked := minf(t, touched(0))
			at += ahead * walked * _n(&"ALARM_PACE")
			var since := t - touched(0)
			if since <= 0.0:
				q.erase("pose")  # it walks
			if since > 0.0 and t < turns:  # the head first, the gun after it
				var share := smoothstep(0.0, 1.0, since / _n(&"ALARM_THINKS"))
				q["pose"] = {"head": Vector3(0.0, 1.1 * share, 0.0), "turn": Vector3(-0.08, 0.5 * share * share, 0.0), "gun": Vector3(0.3 * share, 0.0, 0.0), "free": share, "hand": STARTS["hand"]}
			var meets := smoothstep(0.0, 1.0, (t - turns - _n(&"ALARM_TURNS")) / maxf(0.01, _meets() - turns - _n(&"ALARM_TURNS")))
			var to := _stand(1) + ahead * high * 0.42
			at = at.lerp(to, meets * meets)
			if t >= _meets():
				var back := (t - _meets()) / _n(&"ALARM_GOES")
				at = to + ahead * high * 0.24 * sin(PI * minf(1.0, back))
				if back < 1.0:
					q["pose"] = HITS
				goes = _meets() + _n(&"ALARM_GOES")
			else:
				goes = INF
			if meets > 0.0 and t < _meets():
				q["pose"] = FLEES
		elif t > touched(i) and t < turns:
			q["pose"] = RaidBoardActs.blend({}, STARTS, 1.0 - exp(-(t - touched(i)) * 18.0))
		if t >= turns:
			q["look"] = -ahead
			if i > 0:  # it starts as the light hits it
				var starts := exp(-(t - turns) * 5.0) * smoothstep(0.0, 0.06, t - turns)
				q["pose"] = {"turn": Vector3(-0.3, 0.0, 0.0) * starts, "gun": Vector3(-0.5, 0.3, 0.0) * starts, "head": Vector3(-0.2, 0.0, 0.0) * starts, "hip": Vector3(0.0, -0.05, 0.0) * starts}
		if i == 1 and t >= _meets() and t < goes:  # it is struck from behind
			at -= ahead * high * 0.3 * smoothstep(0.0, 1.0, (t - _meets()) / 0.12)
			q["pose"] = {"turn": Vector3(0.5, 0.0, -0.15), "gun": Vector3(-0.6, 0.3, 0.0)}
		if t >= goes:
			var gone := t - goes
			at -= ahead * (_n(&"ALARM_RUNS") * gone * smoothstep(0.0, 0.25, gone) + (high * 0.3 if i == 1 else 0.0))
			q["pose"] = FLEES
			q["runs"] = 1.0
		q["at"] = (q["at"] as Vector2).lerp(at, near)
		q["packed"] = true


## The red of the beam on unit `id` at `t`: all of it while it is in the beam, and some of it stays once it was touched. It comes from the siren's side, a little round to us.
func _paint(q: Dictionary, id: int, t: float, touch: float) -> void:
	var chest := view.stage.figures.chest(id)
	if chest == Vector3.INF or _t < 0.0:
		return
	var metre := view.look.metre
	var to := Vector2(chest.x, chest.z) / metre - (_run["siren"] as Vector2)
	var on := maxf(pow(absf(_way().dot(to.normalized())), _n(&"ALARM_HARD")) * smoothstep(-0.25, 0.0, t - touch), 0.35 * exp(-maxf(0.0, t - touch) * 0.8) if t >= touch else 0.0)
	var us := view.stage.figures.facing.z
	var side := (Vector2(-to.x, -to.y).normalized() * 0.6 + Vector2(us.x, us.z).normalized()).normalized() * _high() * 2.5 * metre
	q["glow_at"] = Vector4(chest.x + side.x, chest.y + _high() * metre, chest.z + side.y, _high() * 8.0 * metre)
	q["glow_color"] = view.look.enemy.srgb_to_linear() * _n(&"ALARM_LIGHT") * on * _dies()


## The way (city, 1 long) the beam points, with one of its two ends.
func _way() -> Vector2:
	return _ahead().rotated(float(_run["from"]) + float(_run["turns"]) * TAU * _n(&"ALARM_ROUNDS") * _t)


func _dies() -> float:
	return smoothstep(0.0, 0.25, _t) * (smoothstep(0.1, 0.6, view.stage.near()) if _over else 1.0)


func advance(delta: float) -> void:
	_flip(delta)
	if _run.is_empty():
		return
	if view.stage.near() < 0.02 and (_t >= 0.0 or _over):
		_clear()
		return
	var metre := view.look.metre
	var high := _high() * metre
	var there: Vector2 = _run["siren"]
	var ground := RaidBoardFigures.ROAD * metre
	siren.visible = view.stage.near() > 0.3
	siren.transform = Transform3D(Basis(Vector3.UP, atan2(_ahead().x, _ahead().y)).scaled(Vector3.ONE * high), Vector3(there.x * metre, ground, there.y * metre))
	if _t < 0.0:
		return
	_t += delta
	var way := _way()
	var dies := _dies()
	var lamp := Vector3(there.x * metre, ground + high * LAMP_AT, there.y * metre)
	_shine(way, lamp, ground, dies)
	var first: int = _run["us"][0]
	var chest := view.stage.figures.chest(first)
	if chest == Vector3.INF:
		return
	var to := Vector2(chest.x - lamp.x, chest.z - lamp.z).normalized()
	_shadow(first, lamp + Vector3.UP * high * 0.5, ground, pow(absf(way.dot(to)), _n(&"ALARM_HARD")) * dies)  # it shines to both sides
	if _t >= _meets() and not _hit:
		_hit = true
		view.marks.hits.knock(Vector2(0.4, -0.9), _n(&"ALARM_KNOCK"))


## The beam along `way` from `lamp` (world): on the wet road, in the air and on the drops that fall through it.
func _shine(way: Vector2, lamp: Vector3, ground: float, dies: float) -> void:
	var metre := view.look.metre
	var long := _n(&"ALARM_BEAM") * metre
	beam.visible = dies > 0.01
	beam.transform = Transform3D(Basis(Vector3(-way.y, 0.0, way.x) * long, Vector3.UP * long, Vector3(way.x, 0.0, way.y) * long), Vector3(lamp.x, ground + OVER_ROAD * metre, lamp.z))
	var red := view.look.enemy
	_tone(_road, Color(red, _n(&"ALARM_STRONG") * dies))
	var to_us := view.stage.figures.facing.z
	for i in _air.size():
		var flat := way * (1.0 if i == 0 else -1.0)
		var goes := (Vector3(flat.x, 0.0, flat.y) + Vector3.DOWN * (lamp.y - ground) / (long * 0.6)).normalized()  # it comes down to what it lights
		_air[i].global_transform = Transform3D(Basis(goes.cross(to_us).normalized() * long * 0.7, to_us * long, goes * long * 0.7), lamp)
		_air[i].visible = beam.visible
		_tone(_air[i], Color(red, _n(&"ALARM_AIR") * dies))
	for i in _rain.size():
		_rain[i].visible = i == (0 if Settings.reduce_effects else int(_t * RAIN_FAST) % RAINS)
		_tone(_rain[i], Color(red.lerp(Palette.NO_TINT, 0.45), _n(&"ALARM_RAIN") * dies))


func _tone(node: MeshInstance3D, tone: Color) -> void:
	(node.material_override as StandardMaterial3D).albedo_color = tone


## Back on the map the sign of everybody it fooled flips over, one after another.
func _flip(delta: float) -> void:
	if _told == INF:
		return
	if view.stage.near() > 0.05:
		_told = 0.0
		return
	_told += delta
	for i in _fooled.size():
		var share := clampf((_told - _n(&"ALARM_FLIPS") * i) / _n(&"FLIP"), 0.0, 1.0)
		if share < 1.0:
			view.marks.sizes[_fooled[i]] = maxf(0.12, absf(cos(share * PI))) * (1.0 + 0.5 * sin(share * PI))
		else:
			view.marks.sizes.erase(_fooled[i])
	if _told > _n(&"ALARM_FLIPS") * _fooled.size() + _n(&"FLIP") + _n(&"ALARM_SHOWS"):
		_unflip()


func _unflip() -> void:
	_told = INF
	for id in _fooled:
		view.marks.sizes.erase(id)
	_fooled.clear()


func symbol(u: Dictionary) -> Dictionary:
	var i := _fooled.find(int(u["id"]))
	return {"before": true} if _told < INF and i >= 0 and _told < _n(&"ALARM_FLIPS") * i + _n(&"FLIP") * 0.5 else {}


## Round each that has flipped: an arrow that turns back.
func draws(layer: StringName, on: Control) -> void:
	if layer != &"symbols" or _told == INF or view.stage.near() > 0.05:
		return
	var k := view.marks.k()
	for i in _fooled.size():
		var t := _told - _n(&"ALARM_FLIPS") * i
		if t <= 0.0 or not view.marks.beads._seen.has(_fooled[i]):
			continue
		var at: Vector2 = view.marks.beads._seen[_fooled[i]]
		var r := view.look.unit_px * 1.7 * k
		var goes := smoothstep(0.0, _n(&"FLIP"), t) * PI * 1.35
		var tone := Color(view.look.trap_color("ORDERS"), 1.0 - smoothstep(_n(&"FLIP") + _n(&"ALARM_SHOWS") * 0.5, _n(&"FLIP") + _n(&"ALARM_SHOWS"), t))
		on.draw_arc(at, r, -0.3, -0.3 - goes, 24, tone, 5.0 * k, true)
		var tip := at + Vector2.from_angle(-0.3 - goes) * r
		var along := Vector2.from_angle(-0.3 - goes - PI * 0.5)
		on.draw_colored_polygon(PackedVector2Array([tip + along * 13.0 * k, tip + along.orthogonal() * 10.0 * k, tip - along.orthogonal() * 10.0 * k]), tone)


## Its own shadow jumps ahead of the one in front, away from the lamp.
func _shadow(id: int, lamp: Vector3, ground: float, strong: float) -> void:
	var figures := view.stage.figures
	var model: Node3D = figures._bodies[id].get_node("Model")
	var high := _high() * view.look.metre
	var chest := figures.chest(id)
	for leg in 2:
		var shin: Node3D = model.get_node("shin%d" % leg)
		var foot := Vector3(shin.global_position.x, ground, shin.global_position.z)
		shade.shadow("leg %d" % leg, lamp, PackedVector3Array([chest, shin.global_position, foot]), high * 0.2, ground, strong)
	shade.shadow("body", lamp, PackedVector3Array([(model.get_node("head") as Node3D).global_position + Vector3.UP * high * 0.1, chest, chest + Vector3.DOWN * high * 0.35]), high * 0.5, ground, strong)


## When the beam reaches the `i`-th of them.
func touched(i: int) -> float:
	return _run["touched"][i]


## When the one in front runs into the one behind.
func _meets() -> float:
	return touched(0) + _n(&"ALARM_THINKS") + _n(&"ALARM_TURNS") + _n(&"ALARM_BACK")


## When they have run into each other and are off.
func facts() -> Dictionary:
	return {} if _run.is_empty() or _t < 0.0 else {"last": _meets() - _t, "settled": _meets() - _t, "turned": _meets() + _n(&"ALARM_GOES") + _n(&"ALARM_EMPTY") - _t}


## Our siren: a pole on a foot, a horn to each side and the lamp, 1 high.
func _siren() -> ArrayMesh:
	var parts := RaidBoardParts.new(1.0)
	var steel := view.look.pavement.lightened(0.2)
	parts.box(Vector3(0, 0.04, 0), Vector3(0.34, 0.08, 0.34), steel.darkened(0.4))
	parts.box(Vector3(0, 0.38, 0), Vector3(0.07, 0.64, 0.07), steel)
	parts.box(Vector3(0, 0.66, 0), Vector3(0.36, 0.2, 0.26), Palette.PENCIL_PLAN)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(side * 0.24, 0.66, 0.06), Vector3(0.14, 0.15, 0.2), steel.lightened(0.2), Vector3(0, side * 0.5, 0))
		parts.box(Vector3(side * 0.31, 0.66, 0.13), Vector3(0.05, 0.22, 0.26), Palette.VINYL_INK, Vector3(0, side * 0.5, 0))
	var red := view.look.enemy
	red.a = RaidBoardParts.LAMP
	parts.box(Vector3(0, LAMP_AT, 0), Vector3(0.2, 0.2, 0.2), red)
	parts.box(Vector3(0, LAMP_AT + 0.12, 0), Vector3(0.24, 0.04, 0.24), Palette.VINYL_INK)
	return parts.commit()


## Two wedges of light from the middle to both sides along z, 1 long, that thin out to their ends and their sides.
static func _beam() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := ACROSS
	var along := RaidBoardTorches.LONG
	for way: float in [1.0, -1.0]:
		for k in along.size() - 1:
			for i in across.size() - 1:
				for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
					var side: Vector2 = across[q[0]]
					var far: Vector2 = along[q[1]]
					st.set_color(Color(Palette.NO_TINT, side.y * lerpf(far.y, 1.0 - far.x, 0.6)))
					st.add_vertex(Vector3(side.x * SPREAD * far.x, 0.0, way * far.x))
	return st.commit()


## Drops that fall through it, picture `n` of them: short upright strokes, two crossed blades each.
func _drops(n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := _high() / _n(&"ALARM_BEAM")
	for i in DROPS:
		var luck := func(k: int) -> float: return RaidBoardEffects.luck(i * 7 + n * 331 + k)
		var far: float = lerpf(0.06, 0.95, luck.call(1))
		var side: float = (luck.call(2) * 2.0 - 1.0) * 0.8
		var foot := Vector3(side * SPREAD * far, high * 1.1 * luck.call(3), far * (1.0 if i % 2 == 0 else -1.0))
		var long := high * DROP.x * lerpf(0.5, 1.0, luck.call(4))
		for blade: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			var w := blade * high * DROP.y
			for p: Array in [[foot - w, 0.0], [foot + w, 0.0], [foot + Vector3.UP * long + w, 1.0], [foot - w, 0.0], [foot + Vector3.UP * long + w, 1.0], [foot + Vector3.UP * long - w, 1.0]]:
				st.set_color(Color(Palette.NO_TINT, float(p[1]) * (1.0 - far * 0.7) * (1.0 - absf(side) * 0.6)))
				st.add_vertex(p[0])
	return st.commit()
