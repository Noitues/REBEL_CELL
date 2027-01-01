class_name RaidBoardAlarm
extends RaidBoardPart
## FALSE ALARM from close, the first time it is burned in a raid (docs/storyboards/raid/false_alarm.md): our siren goes off in the street behind a group, its hard
## red beam turns over the wet road; those in the rear turn to it, the one in front walks on alone until its own shadow jumps ahead of it, then it stops,
## turns and runs into the one behind. They run back into the light and the street is empty. After that the map tells it (RaidBoardAsh). View only.

const WORD := &"FALSE ALARM"
const TROOPER := "TROOPER"
## Those behind the first one stand so far from it along the street, and aside (own heights).
const BEHIND: Array[Vector2] = [Vector2(1.75, 0.34), Vector2(2.75, -0.42), Vector2(3.6, 0.26)]
## The siren: how high it stands (own heights of the troopers), and its light on it.
const LAMP_AT := 0.86
## Its beam: how wide at its end (share of its length), how high over the road.
const SPREAD := 0.24
const OVER_ROAD := 0.5
## How one runs from it, and stands as it has run into another.
const FLEES := {"turn": Vector3(0.34, 0.0, 0.0), "gun": Vector3(-0.3, 0.2, 0.0)}
const HITS := {"turn": Vector3(-0.4, 0.0, 0.12), "hip": Vector3(0.0, -0.04, -0.16), "gun": Vector3(-0.8, 0.5, 0.0), "head": Vector3(-0.3, 0.0, 0.0)}

var siren := MeshInstance3D.new()
var beam := MeshInstance3D.new()
var shade := RaidBoardArcs.new()
var _run: Dictionary = {}  # {us: ids, the one in front first, way: city points from there back up the street, siren: city point}
var _t := -1.0  # seconds since it went off, less than 0 before
var _hit := false
var _over := false
var _lit := false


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
	beam.mesh = _beam()
	var mat := RaidBoardGlare.light(0)
	mat.render_priority = RaidBoardFigures.ORDER - 1  # on the road: whoever walks there stands before it
	beam.material_override = mat
	for node: Node3D in [siren, beam, shade]:
		stage.add_to_city(node)
	siren.visible = false
	beam.visible = false


func opening(_model: RaidBoardModel) -> void:
	_clear()


func leave(phase: StringName) -> void:
	if phase == EVENT:
		_over = not _run.is_empty()


func finishes() -> void:
	_over = not _run.is_empty()


func _clear() -> void:
	_run = {}
	_t = -1.0
	_hit = false
	_over = false
	siren.visible = false
	beam.visible = false
	shade.clear()
	if _lit:
		_lit = false
		view.stage.figures.glow_at = Vector4.ZERO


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
	return {"us": us, "way": way, "siren": on + right * view.look.road_half * _n(&"ALARM_KERB")}


## The way (city, 1 long) the one in front walks.
func _ahead() -> Vector2:
	var way: PackedVector2Array = _run["way"]
	return (way[0] - RaidBoardMarks.along(way, _high() * 2.0)).normalized()


## The frame is on the board: it goes off.
func shown(_before: Dictionary, _frame: Dictionary, jump: bool) -> void:
	if not jump and _t < 0.0 and not _over and not _run.is_empty():
		_t = 0.0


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
	var turn := _turn_of(-_ahead())
	var aside := _n(&"ALARM_ASIDE")
	return wrapf(turn + (aside if absf(wrapf(turn + aside, -180.0, 180.0)) < absf(wrapf(turn - aside, -180.0, 180.0)) else -aside), -180.0, 180.0)


func _turn_of(way: Vector2) -> float:
	return wrapf(rad_to_deg(atan2(-way.y, way.x)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)


## Where the `i`-th of them stands as it goes off (city metres).
func _stand(i: int) -> Vector2:
	var way: PackedVector2Array = _run["way"]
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
		var turns := _n(&"ALARM_LAST") + _n(&"ALARM_APART") * (us.size() - 1 - i) if i > 0 else _n(&"ALARM_STOPS") + _n(&"ALARM_THINKS")
		var goes := _n(&"ALARM_MEET") + (0.12 if i == 0 else 0.0)
		if i > 0:
			goes = _n(&"ALARM_MEET") + _n(&"ALARM_GOES") - _n(&"ALARM_APART") * i
		if i == 0:
			var walked := minf(t, _n(&"ALARM_STOPS"))
			at += ahead * walked * _n(&"ALARM_PACE")
			var since := t - _n(&"ALARM_STOPS")
			if since > 0.0 and t < turns:  # the head first, the gun after it
				var share := smoothstep(0.0, 1.0, since / _n(&"ALARM_THINKS"))
				q["pose"] = {"head": Vector3(0.0, 1.1 * share, 0.0), "turn": Vector3(-0.08, 0.5 * share * share, 0.0), "gun": Vector3(-0.3 * share, 0.4 * share, 0.0)}
			var meets := smoothstep(0.0, 1.0, (t - turns - _n(&"ALARM_TURNS")) / maxf(0.01, _n(&"ALARM_MEET") - turns - _n(&"ALARM_TURNS")))
			var to := _stand(1) + ahead * high * 0.42
			at = at.lerp(to, meets * meets)
			if t >= _n(&"ALARM_MEET"):
				var back := (t - _n(&"ALARM_MEET")) / _n(&"ALARM_GOES")
				at = to + ahead * high * 0.24 * sin(PI * minf(1.0, back))
				if back < 1.0:
					q["pose"] = HITS
				goes = _n(&"ALARM_MEET") + _n(&"ALARM_GOES")
			else:
				goes = INF
			if meets > 0.0 and t < _n(&"ALARM_MEET"):
				q["pose"] = FLEES
		if t >= turns:
			q["look"] = -ahead
		if i == 1 and t >= _n(&"ALARM_MEET") and t < goes:  # it is struck from behind
			at -= ahead * high * 0.3 * smoothstep(0.0, 1.0, (t - _n(&"ALARM_MEET")) / 0.12)
			q["pose"] = {"turn": Vector3(0.5, 0.0, -0.15), "gun": Vector3(-0.6, 0.3, 0.0)}
		if t >= goes:
			var gone := t - goes
			at -= ahead * (_n(&"ALARM_RUNS") * gone * smoothstep(0.0, 0.25, gone) + (high * 0.3 if i == 1 else 0.0))
			q["pose"] = FLEES
			q["runs"] = 1.0
		q["at"] = (q["at"] as Vector2).lerp(at, near)
		q["packed"] = true


func advance(delta: float) -> void:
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
	var turn := TAU * (_t * (0.4 if Settings.reduce_effects else _n(&"ALARM_ROUNDS")) + _n(&"ALARM_FROM"))
	var way := _ahead().rotated(turn)
	var dies := smoothstep(0.0, 0.25, _t) * (smoothstep(0.1, 0.6, view.stage.near()) if _over else 1.0)
	var lamp := Vector3(there.x * metre, ground + high * LAMP_AT, there.y * metre)
	var long := _n(&"ALARM_BEAM") * metre
	beam.visible = dies > 0.01
	beam.transform = Transform3D(Basis(Vector3(-way.y, 0.0, way.x) * long, Vector3.UP * long, Vector3(way.x, 0.0, way.y) * long), Vector3(lamp.x, ground + OVER_ROAD * metre, lamp.z))
	(beam.material_override as StandardMaterial3D).albedo_color = Color(view.look.enemy, _n(&"ALARM_STRONG") * dies)
	var first: int = _run["us"][0]
	var chest := view.stage.figures.chest(first)
	if chest == Vector3.INF:
		return
	var to := Vector2(chest.x - lamp.x, chest.z - lamp.z).normalized()
	var on := pow(maxf(0.0, absf(way.dot(to))), _n(&"ALARM_HARD"))  # it shines to both sides
	_lit = true
	view.stage.figures.glow_at = Vector4(lamp.x, lamp.y, lamp.z, _n(&"ALARM_REACH") * metre)
	view.stage.figures.glow_color = view.look.enemy.srgb_to_linear() * _n(&"ALARM_LIGHT") * lerpf(0.12, 1.0, on) * dies
	_shadow(first, lamp + Vector3.UP * high * 0.5, ground, on * dies)
	if _t >= _n(&"ALARM_MEET") and not _hit:
		_hit = true
		view.marks.hits.knock(Vector2(0.4, -0.9), _n(&"ALARM_KNOCK"))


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


## When they have run into each other and are off.
func facts() -> Dictionary:
	return {} if _run.is_empty() or _t < 0.0 else {"last": _n(&"ALARM_MEET") - _t, "settled": _n(&"ALARM_MEET") - _t, "turned": _n(&"ALARM_MEET") + _n(&"ALARM_GOES") + _n(&"ALARM_EMPTY") - _t}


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


## Two wedges of light from the middle to both sides along z, 1 long, with a hard edge, that thin out.
func _beam() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for way: float in [1.0, -1.0]:
		for q: Array in [[Vector3.ZERO, 1.0], [Vector3(SPREAD, 0.0, way), 0.0], [Vector3(-SPREAD, 0.0, way), 0.0]]:
			st.set_color(Color(Palette.NO_TINT, q[1]))
			st.add_vertex(q[0])
	return st.commit()
