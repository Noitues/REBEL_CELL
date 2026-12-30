class_name RaidBoardRough
extends RaidBoardPart
## RUBBLE and GRIDLOCK as the raid meets them, each one small sign inside the step: who climbs over stones stands part way along the street, a
## piece further with every step; where somebody gets stuck among standing cars, one of them blinks its lights at them. Numbers are in
## content/config/raid_shots/walls.tres.

## A stop in the stones: how far a symbol dips (px at 1080p), for how long (seconds), how many stones roll.
const DIP := 5.0
const DIPS := 0.24
const STONES := 3
## The car that blinks stands so far (px at 1080p) from who is stuck; how long it takes to blink twice.
const CAR := Vector2(-70.0, 30.0)
const BLINKS := 0.4
## How far its light reaches, and the size of a lamp (px at 1080p).
const BEAM := 52.0
const LAMP := 6.0
## Nobody stands nearer to the end of the street than this (share of it): there the corner's own units are.
const LAST := 0.86

var _now: Dictionary = {}
var _climbs: Dictionary = {}  # unit id -> {street, from: share of it, to, a: corner it comes from}
var _stuck: Array[int] = []  # the corners where somebody just got stuck
var _t := INF
var _blink := INF  # seconds since they stand there and the map is there to see it


func opening(_model: RaidBoardModel) -> void:
	_now = {}
	_climbs.clear()
	_stuck.clear()
	_t = INF


func shows(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_now = now
	_stuck.clear()
	var alone := jump or before.is_empty()  # what was before does not matter
	var still := alone or Settings.reduce_motion
	_t = INF if still else 0.0
	_blink = INF if still else 0.0
	var next := {}
	for u: Dictionary in now["units"]:
		var id := int(u["id"])
		if u["out"] or int(u["corner"]) < 0:
			continue
		var was := RaidBoardRams.unit_of(before, id)
		if u.get("stuck") != null and (was.is_empty() or was.get("stuck") == null) and _is_grid(int(u["corner"])) and not still and not _stuck.has(int(u["corner"])):
			_stuck.append(int(u["corner"]))
		var old: Dictionary = _climbs.get(id, {}) if not alone else {}
		var e := int(u["smash"])
		if e >= 0 and _is_rubble(e):
			var steps := view.look.number(&"RUBBLE_STEPS")
			var to := clampf(1.0 - float(u.get("smash_left", steps)) / steps, 0.0, LAST)
			next[id] = {"street": e, "a": int(u["corner"]), "to": to, "from": to if still else float(old.get("to", 0.0))}
		elif not old.is_empty() and int(old["a"]) == int(u["corner"]) and old["to"] > 0.0 and now["did"] == "step":  # over it: its next step takes it to the corner
			next[id] = {"street": old["street"], "a": old["a"], "to": LAST, "from": LAST if still else float(old["to"])}
		elif not old.is_empty() and int(old["a"]) == int(u["corner"]) and now["did"] != "step":
			next[id] = {"street": old["street"], "a": old["a"], "to": old["to"], "from": old["to"]}
		elif not old.is_empty() and not still and _other_end(int(old["street"]), int(old["a"])) == int(u["corner"]):
			next[id] = {"street": old["street"], "a": old["a"], "to": 1.0, "from": old["to"], "off": true}
	_climbs = next
	if not still:
		for q: Dictionary in _climbs.values():
			if q["to"] > q["from"] and not q.has("off"):
				view.stage.props.debris.throw(view.stage.props.world(_at(q, q["to"])), STONES, "RAM")


func _is_rubble(e: int) -> bool:
	return (view.model.data["works"]["rubble"] as Array).has(float(e))


func _is_grid(n: int) -> bool:
	return (view.model.data["works"]["grid"] as Array).has(float(n))


func _other_end(e: int, n: int) -> int:
	var s: Dictionary = view.model.data["streets"][e]
	return int(s["b"]) if int(s["a"]) == n else int(s["a"])


## The place (city metres) `share` of the way along the street of climb `q`.
func _at(q: Dictionary, share: float) -> Vector2:
	var way := view.model.path([int(q["a"]), _other_end(int(q["street"]), int(q["a"]))])
	return RaidBoardMarks.along(way, PencilShapes.length_of(way) * share)


## Where on its street climb `q` is just now, 0 to 1.
func _share(q: Dictionary) -> float:
	return lerpf(q["from"], q["to"], smoothstep(0.0, 1.0, _t / view.look.step_seconds))


func advance(delta: float) -> void:
	_t += delta
	if _t > view.look.step_seconds and view.stage.near() < 0.01:
		_blink += delta


func finishes() -> void:
	_t = INF
	_blink = INF


func symbol(u: Dictionary) -> Dictionary:
	if not _climbs.has(int(u["id"])):
		return {}
	var q: Dictionary = _climbs[int(u["id"])]
	if _t >= view.look.step_seconds and q.has("off"):
		return {}
	var out := {"at": _at(q, _share(q))}
	var since := _t - view.look.step_seconds
	if since > 0.0 and since < DIPS:
		out["by"] = Vector2.DOWN * DIP * view.marks.k() * sin(PI * since / DIPS)
	return out


func stands(units: Dictionary, _delta: float) -> void:
	for id: int in _climbs:
		var q: Dictionary = _climbs[id]
		if not units.has(id) or q.has("off") and _t >= view.look.step_seconds:
			continue
		var share := _share(q)
		units[id]["at"] = _at(q, share)
		units[id]["look"] = (_at(q, minf(1.0, share + 0.05)) - _at(q, maxf(0.0, share - 0.05))).normalized()
		units[id]["ram"] = 0.0


## The lights of the car that blinks: two lamps and what they shine on.
func draws(layer: StringName, on: Control) -> void:
	if layer != &"over" or _stuck.is_empty() or view.stage.near() >= 0.5:
		return
	var since := _blink
	if since <= 0.0 or since > BLINKS or (since > BLINKS * 0.35 and since < BLINKS * 0.55):
		return
	var k := view.marks.k()
	for n in _stuck:
		var at := view.stage.pixel(view.model.corners[n]) + CAR * k
		var way := -CAR.normalized()
		var side := way.orthogonal() * LAMP * 1.3 * k
		on.draw_colored_polygon(PackedVector2Array([at - side, at + way * BEAM * k - side * 2.6, at + way * BEAM * k + side * 2.6, at + side]), Color(view.look.lamp, 0.6))
		for s: float in [-1.0, 1.0]:
			on.draw_circle(at + side * s, (LAMP + 2.5) * k, Palette.VINYL_EXTRUDE, true, -1.0, true)
			on.draw_circle(at + side * s, LAMP * k, view.look.lamp.lightened(0.5), true, -1.0, true)
