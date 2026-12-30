class_name RaidBoardGates
extends RaidBoardPart
## STEEL GATES as the raid meets them: their leaves run together and knock, bow under a truck's blows, and one of them goes with its plough in
## the end. Joined after RaidBoardRams, which drives the truck. RaidBoardWorks has the gates themselves; times are in
## content/config/raid_shots/walls.tres.

## The knock of two leaves: how many times it swings, how long (seconds), sparks along the ground to each side.
const SWINGS := 2.0
const KNOCKS := 0.18
const SPARKS := 5
const TORN_SPARKS := 14
## A little dust where they meet, and where a leaf falls.
const DUST := 0.12

var _now: Dictionary = {}
var _knock := INF  # seconds since two leaves met
var _break: Dictionary = {}  # {street, id: the truck, way: city, t: seconds since it broke through, less than 0: until, carried}


func built(stage: RaidBoardStage) -> void:
	if not stage.works.met.is_connected(_on_met):
		stage.works.met.connect(_on_met)


func opening(_model: RaidBoardModel) -> void:
	_now = {}
	_break = {}
	_knock = INF


func takes(what: StringName) -> bool:
	return what == GATES


func shows(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_now = now
	_land()
	_knock = INF
	var works := view.stage.works
	var still := jump or before.is_empty() or Settings.reduce_motion
	if not jump and not before.is_empty():
		for e in RaidBoardRams.broken(before, now):
			if works.is_gate(e) and still:
				works.tear(e, _way(before, e))
			elif works.is_gate(e):
				var us := RaidBoardRams.rammers(before, e)
				_break = {"street": e, "id": us[0], "way": _way(before, e), "t": -view.stage.props.walls.ram_after, "carried": false}
	for g: Dictionary in now["gates"]:
		for e: float in g["streets"]:
			if works.is_gate(int(e)) and (not works.gate(int(e))["torn"] or not RaidBoardRams.rammers(now, int(e)).is_empty()) and int(_break.get("street", -1)) != int(e):
				_bow(int(e))


## The leaves of gate `e` are bent as far as the blows it has had.
func _bow(e: int) -> void:
	var full := roundi(view.look.number(&"GATE_STEPS") + (view.look.number(&"GARAGE_STEPS") if _has_garage() else 0.0))
	var left := RaidBoardRams.left_of(_now, e, full)
	view.stage.works.bend(e, clampf(float(full - left) / full, 0.0, 1.0), _way(_now, e))


func _has_garage() -> bool:
	return (view.model.data["sites"] as Array).any(func(q: Dictionary) -> bool: return q["kind"] == RaidBoardRams.GARAGE)


## The way (city) the first truck at gate `e` drives at it.
func _way(f: Dictionary, e: int) -> Vector2:
	var us := RaidBoardRams.rammers(f, e)
	if us.is_empty():
		return Vector2.ZERO
	var m := view.model.middle(e)
	return m[1] * signf((m[0] - view.model.corners[int(RaidBoardRams.unit_of(f, us[0])["corner"])]).dot(m[1]))


func _on_met(e: int) -> void:
	if Settings.reduce_motion:
		return
	_knock = 0.0
	var at := view.stage.props.at_street(e)
	var along := view.stage.props.over_street(e).x
	for side: float in [-1.0, 1.0]:
		view.stage.props.debris.sparks(at, SPARKS, along * side)
	view.stage.props.debris.dust(at, DUST)


func advance(delta: float) -> void:
	if _knock < KNOCKS:
		_knock += delta
		if not view.marks.hits.striking():
			var share := clampf(_knock / KNOCKS, 0.0, 1.0)
			view.marks.hits.kick = Vector2(0.4, 1.0) * sin(share * TAU * SWINGS) * (1.0 - share) * view.look.number(&"GATE_KNOCK") * view.marks.k()
	if _break.is_empty():
		return
	var was := float(_break["t"])
	_break["t"] = was + delta
	var e := int(_break["street"])
	if was < 0.0 and float(_break["t"]) >= 0.0:
		var way: Vector2 = _break["way"]
		view.stage.works.tear(e, way)
		var debris := view.stage.props.debris
		var at := view.stage.props.at_street(e)
		debris.flash(at, 0.6)
		debris.sparks(at, TORN_SPARKS, Vector3(way.x, 0, way.y))
		debris.dust(at, 0.5)
		_break["carried"] = view.stage.near() > 0.5 and view.at_event()
	if float(_break["t"]) >= view.look.number(&"GATE_CARRY"):
		var carried: bool = _break["carried"]
		_break["carried"] = false
		if carried:
			view.stage.works.drop(e)
			var way: Vector2 = _break["way"]
			view.stage.props.debris.sparks(_nose, TORN_SPARKS, Vector3(way.x, 0, way.y))
			view.stage.props.debris.dust(_nose, DUST)
		_break = {}


var _nose := Vector3.ZERO  # where the plough is


## The leaf goes with the plough.
func stands(units: Dictionary, _delta: float) -> void:
	if _break.is_empty() or not _break["carried"] or not units.has(_break["id"]):
		return
	var q: Dictionary = units[_break["id"]]
	var at: Vector2 = q["at"] + q["look"] * view.look.body_high * view.stage.bulk * RaidBoardRams.NOSE
	_nose = view.stage.props.world(at)
	view.stage.works.carry(int(_break["street"]), at, q["look"])


## What was under way has happened.
func _land() -> void:
	if not _break.is_empty():
		view.stage.works.tear(int(_break["street"]), _break["way"])
	_break = {}


func finishes() -> void:
	_land()
	_knock = INF


## The bars of the gates on the map.
func draws(layer: StringName, on: Control) -> void:
	if layer != &"under" or _now.is_empty() or view.stage.near() >= 0.5:
		return
	for g: Dictionary in _now["gates"]:
		for n: float in g["streets"]:
			var e := int(n)
			if not view.stage.works.is_gate(e):
				continue
			var q := view.stage.works.gate(e)
			var m := view.model.middle(e)
			var at := view.stage.pixel(m[0])
			var blow: Vector2 = q["blow"]
			var push := (view.stage.pixel(m[0] + blow * 10.0) - at).normalized() if blow != Vector2.ZERO else Vector2.ZERO
			RaidBoardWallMarks.gate(on, at, (view.stage.pixel(m[0] + m[1] * 10.0) - at).normalized(), push, view.look.barrier_px * view.marks.k(), q["open"], q["bent"], q["torn"], view.look.steel, view.look.border, q["lit"], view.marks.k())
