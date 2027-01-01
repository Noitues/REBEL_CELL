class_name RaidBoardSpill
extends RaidBoardPart
## SPILL (docs/storyboards/raid/spill.md), package 7 of the raid board: a roadblock comes down just ahead of a BIKE at full speed. The camera stands
## beside the road; the bike comes into the picture, leans over and runs its front wheel into a post of the stall. The post bends and breaks, the bike
## falls on its side and the cloth comes down on it (RaidBoardBrokenStall): it lies there, stuck but whole; those behind it brake. It lies for as long as it is held. View only; its clock runs from the cue "spill".

const KIND := "BIKE"
## It is seen from so far off (metres), at most.
const COMES := 130.0
const SKID_POINTS := 16
const SKID_HIGH := 0.35
## The wet it slips on: a sheet in two halves, widest in the middle, and the long neon of the street upside down in it. Of the sheet: from and to which share
## of the way, how wide (own heights). Of the neon: at which share, how far aside, how long and how wide, its colour (`_neon`).
const WET: Array[Vector3] = [Vector3(0.5, 1.0, 1.5), Vector3(0.0, 0.5, 1.5)]
const SHINES: Array[Array] = [[0.05, 0.1, 0.8, 0.09, 0], [0.16, -0.1, 1.1, 0.16, 1], [0.27, 0.12, 1.2, 0.07, 2], [0.38, 0.0, 1.35, 0.2, 0], [0.5, -0.08, 1.3, 0.08, 3], [0.6, 0.1, 1.3, 0.17, 1],
		[0.72, 0.0, 1.15, 0.07, 2], [0.83, -0.05, 0.95, 0.13, 0], [0.94, 0.05, 0.6, 0.07, 3]]
## Seconds between two showers of sparks under it.
const SPARKS_EVERY := 0.07
const HITS := 0.5
## The camera looks so far (radians) from the side on where it is going.
const SEEN_FROM := 0.35
## Whoever brakes behind it dips so fast again.
const NODS := 6.0
const WHEELS := {"spin": 18.0}
## Its headlamp is so far before its middle (own heights).
const LAMP := 0.6
## Its front wheel, too.
const WHEEL := 0.62

var _wet: RaidBoardWet
var skids := RaidBoardTrails.new()
var _lay: RaidBoardLaydown
var _run: Dictionary = {}  # what is on: {frame, id: the bike, to: where it will lie (city), way: the way it goes, wall: the middle of the roadblock, comes: metres it has before it, waits: unit id -> second it is held}
var _t := 0.0
var _aim := 0.0  # the second it brakes
var _sparked := 0.0
var _done: Dictionary = {}
var _over := false
var _broken: RaidBoardBrokenStall
var _stood: MeshInstance3D  # the stall it stands in for, and its mesh
var _stood_mesh: Mesh
var _hows: Dictionary = {}  # unit id -> to which side it fell (RaidBoardLaydown.fallen)
var _lies: Dictionary = {}  # bikes that lie on the road (unit id -> seconds since they get up; less than 0: they do not yet)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(skids) and skids.get_parent() == null:  # no city was built: it never got there
		skids.free()


func built(stage: RaidBoardStage) -> void:
	_lay = RaidBoardLaydown.new(view.look)
	if skids.get_parent() == null:
		stage.add_to_city(skids)


func opening(_model: RaidBoardModel) -> void:
	_end()
	_lies.clear()
	_hows.clear()
	skids.clear()
	_dry()


func leave(phase: StringName) -> void:
	if phase == EVENT:
		_end()


func finishes() -> void:
	_over = true


func _end() -> void:
	_run = {}
	_unbreak()
	_done.clear()
	_over = false


func _n(name: StringName) -> float:
	return view.look.number(name)


func _high() -> float:
	return view.look.body_high * view.look.low_bulk


## The combo SPILL of `frame`, empty when it has none.
static func spill_of(frame: Dictionary) -> Dictionary:
	for c: Dictionary in frame.get("combos", []):
		if c["word"] == "SPILL":
			return c
	return {}


## The bike of the SPILL in `frame` that is nearest to the roadblock by the streets, where it comes to lie, and who else is held; empty when there is none.
func _plan(frame: Dictionary) -> Dictionary:
	var c := spill_of(frame)
	if c.is_empty() or int(c["street"]) < 0:
		return {}
	var wall: Dictionary = view.model.data["streets"][int(c["street"])]
	var mid := view.model.middle(int(c["street"]))[0]
	var fronts: Array[RaidBoardFront] = [RaidBoardFront.even(view.model, int(wall["a"]), 1.0), RaidBoardFront.even(view.model, int(wall["b"]), 1.0)]
	var best := {}
	var least := INF
	for u: Dictionary in view.marks.frame()["units"]:  # as they were: still on their way
		if u["kind"] != KIND or u["out"] or int(u["corner"]) < 0 or not (c["us"] as Array).has(u["id"]):
			continue
		var far := minf(fronts[0].far_to(int(u["corner"])), fronts[1].far_to(int(u["corner"])))
		if best.is_empty() or far < least or (far == least and int(u["id"]) < int(best["id"])):
			best = u
			least = far
	if best.is_empty():
		return {}
	var n := int(best["corner"])
	var front := fronts[0] if fronts[0].far_to(n) <= fronts[1].far_to(n) else fronts[1]
	var near := int(wall["a"]) if front == fronts[0] else int(wall["b"])
	var corner := view.model.corners[near]  # it comes round this one, up to the roadblock
	var way := (mid - corner).normalized()
	var stall := (frame.get("stalls", []) as Array).any(func(e: float) -> bool: return int(e) == int(c["street"]))
	var post := RaidBoardBrokenStall.post()  # of a stall it strikes the post that is next to the camera
	var to := mid + (way.orthogonal() * post.x + way * (post.z - _n(&"SPILL_SHORT"))) * _high() if stall else mid - way * _high() * _n(&"SPILL_GAP")
	var q := {"frame": frame, "id": int(best["id"]), "to": to, "way": way, "wall": mid, "stall": stall, "street": int(c["street"]), "comes": clampf((to - corner).dot(way), _lay.far, COMES), "waits": {}}
	var right := _right(way)
	q["how"] = RaidBoardLaydown.fallen(way, Vector2(-right.y, right.x))
	var others: Array[Array] = []
	for u: Dictionary in frame["units"]:
		if int(u["hold"]) > 0 and String(u["by"]) == "" and not u["out"] and int(u["corner"]) >= 0 and int(u["id"]) != int(best["id"]) and int(RaidBoardRams.unit_of(view.marks.frame(), int(u["id"])).get("hold", 0)) == 0:
			others.append([view.model.corners[int(u["corner"])].distance_to(to), int(u["id"])])
	others.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	q["waits"][q["id"]] = 0.0
	for i in others.size():
		q["waits"][others[i][1]] = _n(&"SPILL_NEXT") * (i + 1)
	return q


## It is seen from beside the road, going to the left.
func behind() -> float:
	if not String(view.what().get("list", "")).begins_with("SPILL"):
		return INF
	var q := _run if not _run.is_empty() else _plan(view.marks.coming())
	if q.is_empty():
		return INF
	var right := _right(q["way"])
	return wrapf(rad_to_deg(atan2(right.x, right.y)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)


## To the right in the picture, over the ground.
static func _right(way: Vector2) -> Vector2:
	return (-way).rotated(SEEN_FROM)


## The stall it breaks stands where the other one did, as long as the camera is there.
func _break(q: Dictionary) -> void:
	_stood = view.stage.props.walls.standing.get(int(q["street"]))
	if not q["stall"] or _stood == null or _stood.mesh == null or _stood.get_child_count() == 0:  # it is not there yet
		_stood = null
		return
	_stood_mesh = _stood.mesh
	_stood.mesh = null
	for n in _stood.get_children():
		(n as Node3D).visible = false
	_broken = RaidBoardBrokenStall.new(view.look)
	view.sink_before(q["wall"], _n(&"SPILL_SINKS"))  # no roof before the stall
	view.stage.add_to_city(_broken)
	var way: Vector2 = q["way"]
	var near := way.orthogonal()
	_broken.transform = Transform3D(Basis(Vector3(near.x, 0.0, near.y), Vector3.UP, Vector3(way.x, 0.0, way.y)).scaled(Vector3.ONE * _high() * view.look.metre), _world(q["wall"]) + Vector3.UP * RaidBoardFigures.ROAD * view.look.metre)


func _unbreak() -> void:
	if _broken != null:
		_broken.queue_free()
		view.sink_before(Vector2.INF, 0.0)
		view.stage.lamps.erase(&"broken")
		if is_instance_valid(_stood):
			_stood.mesh = _stood_mesh
			for n in _stood.get_children():
				(n as Node3D).visible = true
	_broken = null
	_stood = null


## "victim": the bike, its slide and the roadblock.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	var q := _run if not _run.is_empty() else _plan(frame)
	if q.is_empty() or what != "victim":
		return PackedVector2Array()
	return PackedVector2Array([q["wall"], q["to"], q["to"] - q["way"] * _high() * _n(&"SPILL_SEEN")])


## Cue {do: "part", what: "spill", aim: seconds until the bike brakes}.
func cue(q: Dictionary) -> void:
	if q.get("what", "") != "spill" or Settings.reduce_motion:
		return
	_end()
	_run = _plan(view.marks.coming())
	_t = 0.0
	_aim = float(q.get("aim", 0.0))
	if not _run.is_empty():
		_hows[_run["id"]] = _run["how"]
		_lay.before_a_wall(not _run["stall"])
	_sparked = 0.0


## Seconds since the first of them lies still.
func _since() -> float:
	return _t - _aim - _lay.stops()


func met(u: Dictionary) -> float:
	var id := int(u["id"])
	if _run.is_empty() or _over or not (_run["waits"] as Dictionary).has(id):
		return INF
	return _since() - float(_run["waits"][id])


## "contact": its wheel is in the post; "settled": the post breaks, and nothing holds it any more.
func facts() -> Dictionary:
	return {"contact": _aim + _lay.strikes() - _t, "settled": _aim + _lay.gives() - _t} if not _run.is_empty() else {}


func loop_round(combo: Dictionary) -> PackedVector2Array:
	if _run.is_empty() or combo["word"] != "SPILL":
		return PackedVector2Array()
	var at := view.stage.city_point(view.stage.pixel(_run["to"]) + Vector2.UP * view.stage.px(_high()) * _n(&"SPILL_RISEN"))  # round the bike as it lies and what it lies before
	if _run["stall"]:  # round its front wheel, the cloth on it and the post
		var beads := view.stage.city_point(view.stage.pixel(view.marks.spots().get(_run["id"], _run["to"])) + Vector2.DOWN * (view.stage.px(view.stage.figures.below(_run["id"])) + view.stage.px(_high()) * _n(&"SPILL_BEADS")))  # inside it, not on its line
		return PackedVector2Array([at - _run["way"] * _high() * 0.45, at + _run["way"] * _high() * _n(&"SPILL_LOOP"), beads])
	return PackedVector2Array([at - _run["way"] * _high() * 0.35, view.stage.city_point(view.stage.pixel(_run["wall"]) + Vector2.UP * view.stage.px(_high()) * 0.3)])


func shown(_before: Dictionary, frame: Dictionary, jump: bool) -> void:
	if not _run.is_empty() and not is_same(frame, _run["frame"]):
		_end()
	var held := {}
	for u: Dictionary in frame["units"]:
		if int(u["hold"]) > 0 and String(u["by"]) == "" and not u["out"]:
			held[int(u["id"])] = true
	for id: int in _lies.keys():
		if held.has(id):
			continue
		_dry()
		skids.draw("%d" % id, PackedVector3Array(), 0.0, Palette.INK, Vector3.UP)
		for i in WET.size():
			skids.draw("%d slick" % id if i == 0 else "%d slick %d" % [id, i], PackedVector3Array(), 0.0, Palette.INK, Vector3.UP)
		if jump or Settings.reduce_motion:
			_lies.erase(id)
		elif float(_lies[id]) < 0.0:
			_lies[id] = 0.0
	for id: Variant in spill_of(frame).get("us", []):
		var u := RaidBoardRams.unit_of(frame, int(id))
		if held.has(int(id)) and u["kind"] == KIND:
			_lies[int(id)] = -1.0


func stands(units: Dictionary, _delta: float) -> void:
	if view.stage.near() < 0.01:
		return
	for id: int in _lies:
		if units.has(id):
			units[id]["place"] = _lay.place(_lay.stops(), clampf(float(_lies[id]) / _n(&"SPILL_RISES"), 0.0, 1.0), _hows.get(id, Vector2.ONE))
			units[id]["pose"] = WHEELS if float(_lies[id]) < 0.0 else {}
	if _run.is_empty():
		return
	var first: int = _run["id"]
	for id: int in _run["waits"]:
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		if id != first:
			q["ram"] = exp(-NODS * met(q["unit"])) if not _over and met(q["unit"]) >= 0.0 else 0.0
			continue
		var t := _t - _aim if not _over else _lay.stops()
		q["look"] = _run["way"]
		q["at"] = _lay.at(maxf(t, (_lay.far - float(_run["comes"])) / _lay.speed()), _run["to"], _run["way"])
		q["place"] = _lay.place(t, 0.0, _run["how"])
		view.marks.spots()[id] = q["at"]  # its beads are there
		if t < _lay.down():
			var turned: Vector2 = (_run["way"] as Vector2).rotated(-_lay.place(t, 0.0, _run["how"]).basis.get_euler().y)
			var lamp: Vector2 = (q["at"] + turned * _high() * LAMP) * view.look.metre
			view.stage.props.walls.headlights = PackedVector4Array([Vector4(lamp.x, lamp.y, turned.x * RaidBoardRams.SHINES, turned.y * RaidBoardRams.SHINES)])


func advance(delta: float) -> void:
	skids.visible = view.stage.near() > 0.3
	if _broken == null and not _run.is_empty() and not _over:
		_break(_run)
	if _broken != null:
		_broken.visible = view.stage.near() > 0.3
		var by := _world(_run["wall"]) + Vector3(_run["way"].y, 0.0, -_run["way"].x) * _high() * view.look.metre * 0.6
		view.stage.lamps[&"broken"] = Vector4(by.x, by.z, _n(&"SPILL_WARM_FAR") * view.look.metre, _n(&"SPILL_WARM") * _broken.lit() * smoothstep(0.3, 1.0, view.stage.near()))
	if _wet != null:
		_wet.visible = skids.visible
	for id: int in _lies.keys():
		if float(_lies[id]) >= 0.0:
			_lies[id] = float(_lies[id]) + delta
			if float(_lies[id]) >= _n(&"SPILL_RISES"):
				_lies.erase(id)
	if _run.is_empty():
		return
	_t += delta
	var t := _t - _aim if not _over else _lay.stops()
	_draw_skid(minf(t, _lay.stops()))
	if _broken != null:
		_broken.show_at(clampf((t - _lay.strikes()) / _lay.holds, 0.0, 1.0), clampf((t - _lay.gives()) / _n(&"SPILL_CLOTH"), 0.0, 1.0))
		if t > _lay.gives():
			_broken.fly(delta, view.stage.props.debris.still)
	if _over:
		return
	var at := _lay.at(t, _run["to"], _run["way"])
	var along := Vector3(_run["way"].x, 0.0, _run["way"].y)
	var debris := view.stage.props.debris
	if view.stage.near() > 0.01 and _once("room"):  # no parked car stands where it slides and lies
		var road: Array[PackedVector2Array] = [PackedVector2Array([_lay.at(0.0, _run["to"], _run["way"]), _run["wall"]])]
		view.stage.props.clear_ways(road, _high() * _n(&"SPILL_ROOM"), false)
	if t >= 0.0 and _once("brakes"):
		debris.dust(_world(at), RaidBoardMarks.CREEP_DUST * 2.0)
	if t >= _lay.down() and _once("down"):
		view.marks.hits.knock(Vector2(0.4, 1.0), _n(&"SPILL_KNOCK"))
		view.stage.strike(at, _n(&"SPILL_LIGHT"), view.look.lamp, _n(&"STRIKE_FADES"))
	var wheel := _world(at) + (along * WHEEL + Vector3.UP * 0.3) * _high() * view.look.metre
	if t >= _lay.strikes() and _once("hits"):  # its wheel is in the post
		view.marks.hits.knock(_run["way"], _n(&"SPILL_KNOCK") * 1.4)
		debris.flash(wheel, HITS, view.look.impact)
		debris.sparks(wheel, int(_n(&"SPILL_SPARKS")), -along, 0.6)
	if t >= _lay.gives() and _once("gives"):  # it breaks
		debris.sparks(wheel, int(_n(&"SPILL_SPARKS")), -along, 0.9)
		view.stage.figures.hit(_run["id"], wheel, -along, 0.7, false, along)
	if t >= _lay.brakes and t < _lay.strikes() - SPARKS_EVERY and t - _sparked >= SPARKS_EVERY:
		_sparked = t
		debris.sparks(_world(at), int(_n(&"SPILL_SPARKS")), along)


## The black mark its slide leaves on the road, up to `t`.
func _draw_skid(t: float) -> void:
	_draw_slick()
	if t <= 0.0:
		return
	var pts := PackedVector3Array()
	for k in SKID_POINTS:
		pts.append(_world(_lay.at(t * (1.0 - k / float(SKID_POINTS - 1)), _run["to"], _run["way"])) + Vector3.UP * SKID_HIGH)
	skids.draw("%d" % int(_run["id"]), pts, _n(&"SPILL_SKID") * _high() * view.look.metre, Palette.INK, Vector3.UP)


## What it slips on: the wet of the road shines all along the way it slides, before it gets there.
func _draw_slick() -> void:
	var id := int(_run["id"])
	if _wet != null or Settings.reduce_motion or Settings.reduce_effects:
		return
	var high := _high() * view.look.metre
	var over: Vector2 = (_run["way"] as Vector2).orthogonal() * _high()
	for i in WET.size():
		var pts := PackedVector3Array()
		for k in SKID_POINTS:
			var share := lerpf(WET[i].x, WET[i].y, k / float(SKID_POINTS - 1))
			if i == 1:
				share = WET[i].y - share  # from the middle back
			pts.append(_world(_lay.at(_lay.stops() * share, _run["to"], _run["way"]) + over * 0.12 * (RaidBoardEffects.luck(k + i * 7) - 0.5)) + Vector3.UP * SKID_HIGH * 0.3)
		skids.draw("%d slick" % id if i == 0 else "%d slick %d" % [id, i], pts, WET[i].z * high, view.look.asphalt.lerp(view.look.trap_color("FOAM"), 0.22), Vector3.UP)
	var right := _right(_run["way"])
	var down := Vector2(-right.y, right.x) * _high()  # what shines in the wet runs to the camera
	var columns: Array[Dictionary] = []
	for q in SHINES:
		var top := _lay.at(_lay.stops() * float(q[0]), _run["to"], _run["way"]) + over * float(q[1]) - down * float(q[2]) * 0.5
		columns.append({"at": top, "long": float(q[2]) * _high(), "wide": float(q[3]) * _high(), "tone": _neon(int(q[4]))})
	_dry()
	_wet = RaidBoardWet.new(view.look, columns, down.normalized(), view.look.asphalt)
	_wet.position.y = SKID_HIGH * 0.5
	view.stage.add_to_city(_wet)


func _dry() -> void:
	if _wet != null:
		_wet.queue_free()
	_wet = null


func _neon(i: int) -> Color:
	var tones: Array[Color] = [Palette.NEON_TUBE, view.look.trap_color("FOAM"), view.look.lamp, view.look.border]
	return tones[i]


## True the first time it is asked for `what`.
func _once(what: String) -> bool:
	if _done.has(what):
		return false
	_done[what] = true
	return true


func _world(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y) * view.look.metre
