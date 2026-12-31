class_name RaidBoardBusy
extends RaidBoardPart
## BUSY HANDS (docs/storyboards/raid/busy_hands.md), package 7 of the raid board: a SCOUT cuts one of our traps at its open box, another one goes off
## close by, its current comes down the cable on the road and jumps from the box through the cutter into the SCOUT. It falls to 0s and 1s in a ring round the trap it was cutting, which is whole
## again. The same for every kind of trap. View only; its clock runs from the moment the other trap goes off.

const BRANCHES := 3
const JAGS := 6
## Ends the key of a sticker that is drawn smaller.
const SMALL := " small"
## The spark and the arc have another shape so many times a second.
const FLICKERS := 24.0
## Later the arc takes another shape so many times a second: slowly, for the eye.
const JUMPS := 2.5
## Heights over the street of what runs down it, and of what is cut in the box (own heights).
const LOW := 0.06
const BOX_MIDDLE := 0.4
## The middle of its body, where the bolt goes in.
const BODY := 0.62
## Points of the cable; how the box is turned from the camera (radians); where a trooper's hand is, from its shoulder (heights).
const CABLE := 40
const BOX_TURN := 0.35
const GRASP := Vector3(0.12, -0.3, 0.26)

## How near (own heights) to the trap that goes off somebody has to stand to have done it, and how he does: bent, his gun down on it.
const BY_IT := 2.4
## He stays there until the scout goes to pieces, then he is off to where he is by the rules in so many seconds.
const GOES_ON := 0.5
const HACKS := {"hip": Vector3(0.0, -0.12, 0.04), "turn": Vector3(0.4, 0.0, 0.0), "gun": Vector3(0.45, 0.0, 0.0), "head": Vector3(0.3, 0.0, 0.0), "lead": Vector3(0.0, 0.0, 0.14)}
## Bent over its work; and as the spark goes through it.
const WORKS := {"hip": Vector3(0, -0.13, 0.12), "turn": Vector3(0.2, 0, 0), "feet": -0.06, "lead": Vector3(-0.3, 0.05, 0.16), "head": Vector3(0.45, 0, 0)}
const STIFF := {"hip": Vector3(0, 0.24, -0.02), "turn": Vector3(-0.16, 0, 0), "feet": -0.42, "loose": 0.5, "lead": Vector3(0.12, 0.34, 0.16), "rear": Vector3(0.12, 0.26, -0.16), "others": Vector3(0.12, 0.3, 0), "head": Vector3(-0.5, 0, 0), "whip": Vector3(-0.9, 0, 0), "shake": 0.09}

var trails := RaidBoardTrails.new()
var cables := RaidBoardTrails.new()  # whoever walks there stands before them
var work: RaidBoardWork
var _run: Dictionary = {}  # what is on: {frame, us: ids, saved: id -> corner of the trap it cuts, from: id -> city point, way: id -> the street from the other trap to it, hits: id -> second}
var _t := -1.0  # seconds since the other trap went off, less than 0 before
var _works := 0.0  # seconds they have been seen at it
var _bitten: Dictionary = {}  # corner -> how the bitten sticker there is drawn, until it is whole again
var _whole: Array[int] = []  # corners whose sticker is whole again, still smaller than usual
var _done: Dictionary = {}
var _over := false
var _kept: Dictionary = {}  # unit id -> metres it keeps off the trap


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(trails) and trails.get_parent() == null:  # no city was built: it never got there
		trails.free()
	if what == NOTIFICATION_PREDELETE and is_instance_valid(cables) and cables.get_parent() == null:
		cables.free()


func built(stage: RaidBoardStage) -> void:
	trails.over = true  # over the stickers on the road
	if trails.get_parent() == null:
		stage.add_to_city(trails)
		stage.add_to_city(cables)
	work = RaidBoardWork.new(view.look, _high() * _n(&"BUSY_BOX") * view.look.metre, _high() * view.look.metre)
	stage.add_to_city(work)


func opening(_model: RaidBoardModel) -> void:
	_clear()


func leave(phase: StringName) -> void:
	if phase == EVENT:
		var saved: Array = _run.get("saved", {}).values() if _t >= 0.0 else []
		_clear()
		for n: int in saved:
			view.stage.stickers.glint(n)


func finishes() -> void:
	_over = true
	_heal()
	_grow()
	trails.clear()
	cables.clear()


func _clear() -> void:
	_heal()
	_grow()
	_run = {}
	_t = -1.0
	_works = 0.0
	_done.clear()
	_kept.clear()
	_over = false
	if is_instance_valid(work):
		work.box.visible = false
		work.cutter.visible = false
		work.second.visible = false
	trails.clear()
	cables.clear()


func _n(name: StringName) -> float:
	return view.look.number(name)


func _high() -> float:
	return view.look.body_high * view.look.low_bulk


## The scouts that `frame` puts out at their work, the nearest to the trap that goes off first; empty when there are none.
func _plan(frame: Dictionary) -> Dictionary:
	var trap := int(view.what().get("trap", -1))
	var caught := {}
	for c: Dictionary in frame["combos"]:
		if c["kind"] == "BUSY":
			for id: Variant in c["us"]:
				caught[int(id)] = true
	if caught.is_empty() or trap < 0:
		return {}
	var front := RaidBoardFront.even(view.model, trap, 1.0)
	var us: Array[int] = []
	var saved := {}
	var from := {}
	var way := {}
	for u: Dictionary in view.marks.frame()["units"]:
		var id := int(u["id"])
		var n := int(u["corner"])
		if not caught.has(id) or u["out"] or n < 0:
			continue
		us.append(id)
		saved[id] = n
		from[id] = view.marks.spots()[id] if view.stage.near() > 0.5 and view.marks.spots().has(id) else view.marks.out_from_under(view.model.corners[n], n)
		way[id] = street(view.model, front, trap, n)
	us.sort_custom(func(a: int, b: int) -> bool:
		var far_a := front.far_to(saved[a])
		var far_b := front.far_to(saved[b])
		return a < b if is_equal_approx(far_a, far_b) else far_a < far_b)
	return {"frame": frame, "us": us, "saved": saved, "from": from, "way": way, "hits": {}} if not us.is_empty() else {}


## The way down the streets from corner `from`, where `front` starts, to corner `to`.
static func street(model: RaidBoardModel, front: RaidBoardFront, from: int, to: int) -> PackedVector2Array:
	var way: Array[int] = [to]
	var streets: Array = model.data["streets"]
	while way[0] != from and way.size() <= streets.size():
		var best := -1
		for i in streets.size():
			var a := int(streets[i]["a"])
			var b := int(streets[i]["b"])
			var next := b if a == way[0] else a if b == way[0] else -1
			if next >= 0 and front.far_to(next) < front.far_to(way[0]) and (best < 0 or front.far_to(next) < front.far_to(best) or (front.far_to(next) == front.far_to(best) and next < best)):
				best = next
		if best < 0:
			return PackedVector2Array([model.corners[from], model.corners[to]])  # no street joins them
		way.push_front(best)
	return model.path(way) if way.size() > 1 else PackedVector2Array([model.corners[from], model.corners[to]])


## "victim": the scout and the trap it cuts; "maker": that trap alone.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	var q := _run if not _run.is_empty() else _plan(frame)
	if q.is_empty() or not what in ["victim", "maker"]:
		return PackedVector2Array()
	var first: int = q["us"][0]
	var out := PackedVector2Array([view.model.corners[q["saved"][first]]])
	if what == "victim":
		out.append(q["from"][first])
	return out


## Cue {do: "part", what: "work"}: they are at it.
func cue(q: Dictionary) -> void:
	if q.get("what", "") != "work" or Settings.reduce_motion:
		return
	_clear()
	_run = _plan(view.marks.coming())
	_note_bites()


## How the traps they cut look by now (package 4 draws the bites).
func _note_bites() -> void:
	for n: int in _run.get("saved", {}).values():
		var bite: Dictionary = view.stage.stickers.own.get(n, {})
		if not bite.is_empty() and not String(bite["key"]).ends_with(SMALL):
			_bitten[n] = {"key": bite["key"] + SMALL, "draw": func(on: Control, at: Vector2, r: float) -> void: (bite["draw"] as Callable).call(on, at, r * _n(&"BUSY_SMALL"))}
			view.stage.stickers.own[n] = _bitten[n]


## The other trap goes off.
func _spring() -> void:
	if _t >= 0.0:
		return
	_t = 0.0
	var first := _long(_run["way"][_run["us"][0]])
	for id: int in _run["us"]:
		_run["hits"][id] = _n(&"BUSY_WAITS") + _n(&"BUSY_RUNS") * _long(_run["way"][id]) / maxf(1.0, first)


func _long(way: PackedVector2Array) -> float:
	return PencilShapes.length_of(way)


func falls(u: Dictionary, frame: Dictionary) -> Dictionary:
	var id := int(u["id"])
	if _run.is_empty() or not is_same(frame, _run["frame"]) or not _run["saved"].has(id):
		return {}
	_spring()
	var at: Vector2 = view.model.corners[_run["saved"][id]]
	return {"in": float(_run["hits"][id]) + _n(&"BUSY_STIFF"), "to": Vector2.ZERO, "takes": _n(&"BUSY_FALLS"), "bits": int(_n(&"BUSY_BITS")), "lasts": _n(&"BUSY_LASTS"),
		"way": [Vector3(0.0, 1.1, 0.0), Vector3.ZERO] as Array[Vector3], "round": at, "ring": _n(&"BUSY_RING")}


func shown(_before: Dictionary, frame: Dictionary, _jump: bool) -> void:
	if not _run.is_empty() and not is_same(frame, _run["frame"]):
		_clear()
		return
	if not _run.is_empty():
		_spring()


## When the spark is in its cutters, and when it stands stiff in it: so it is named. It goes to pieces after that.
func facts() -> Dictionary:
	if _run.is_empty() or _t < 0.0:
		return {}
	var hit: float = _run["hits"][_run["us"][0]] - _t
	return {"contact": hit, "settled": hit + _n(&"BUSY_JOLTS")}


func loop_round(combo: Dictionary) -> PackedVector2Array:
	if _run.is_empty() or combo["kind"] != "BUSY":
		return PackedVector2Array()
	var at: Vector2 = view.model.corners[_run["saved"][_run["us"][0]]]
	var r := _high() * _n(&"BUSY_LOOP")
	at = view.stage.city_point(view.stage.pixel(at) + Vector2.UP * view.stage.px(_high()) * _n(&"BUSY_RISEN"))  # round the scout, that stands over it
	var box := view.stage.city_point(view.stage.pixel(_box_at(_run["us"][0])) + Vector2.UP * view.stage.px(_high()) * _n(&"BUSY_RISEN"))
	return PackedVector2Array([at + Vector2(r, 0), at - Vector2(r, 0), at + Vector2(0, r), at - Vector2(0, r), box])


## Whoever stands nearest to the trap that goes off has it at his gun's end until the scout goes to pieces: it was he.
func _by_it(units: Dictionary) -> void:
	var from: Vector2 = (_run["way"][_run["us"][0]] as PackedVector2Array)[0]
	if not _run.has("by"):
		_run["by"] = _nearest(units, from)
		if units.has(_run["by"]):
			_run["by_at"] = units[_run["by"]]["at"]
	if not units.has(_run["by"]):
		return
	var q: Dictionary = units[_run["by"]]
	var gone := (_t - float(_run["hits"][_run["us"][0]]) - _n(&"BUSY_STIFF")) / GOES_ON
	if gone >= 1.0:
		return
	q["at"] = (_run["by_at"] as Vector2).lerp(q["at"], smoothstep(0.0, 1.0, gone))
	if gone > 0.0:
		return
	var off := from - (q["at"] as Vector2)
	if off.length() > 1.0:
		q["look"] = off.normalized()
	q["pose"] = HACKS


## The trooper nearest to `from`, no further off than BY_IT; -1 = nobody.
func _nearest(units: Dictionary, from: Vector2) -> int:
	var best := -1
	var least := _high() * BY_IT
	var ids := units.keys()
	IdSort.sort_ids(ids)
	for id: int in ids:
		var off := from.distance_to(units[id]["at"])
		if units[id]["unit"]["kind"] == "TROOPER" and not _run["saved"].has(id) and off < least:
			best = id
			least = off
	return best


func stands(units: Dictionary, _delta: float) -> void:
	if _run.is_empty() or view.stage.near() < 0.01:
		return
	for id: int in units:  # nobody else walks over the trap we keep while it is what this is about
		if not _run["saved"].has(id):
			for n: int in _run["saved"].values():
				var off: Vector2 = units[id]["at"] - view.model.corners[n]
				if not _kept.has(id):  # no nearer than it was, however near that is
					_kept[id] = clampf(off.length(), _high() * _n(&"BUSY_ROOM") * 0.5, _high() * _n(&"BUSY_ROOM"))
				var room: float = _kept[id]
				if off.length() < room:
					units[id]["at"] = view.model.corners[n] + (off.normalized() if off.length() > 0.1 else Vector2.RIGHT) * room
	if _over:
		return
	if _t >= 0.0:
		_by_it(units)
	for id: int in _run["us"]:
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var to: Vector2 = view.model.corners[_run["saved"][id]] - (q["at"] as Vector2)
		if to.length() > 1.0:
			q["look"] = to.normalized()
			q["at"] = view.model.corners[_run["saved"][id]] - to.limit_length(_high() * _n(&"BUSY_NEAR"))  # right over it
		var there := _box_at(id)
		q["at"] = there - (there - (q["at"] as Vector2)).normalized() * _high() * _n(&"BUSY_STANDS")
		q["look"] = (there - (q["at"] as Vector2)).normalized()
		var hit: float = _t - _run["hits"][id] if _t >= 0.0 else -1.0
		if hit >= 0.0:
			q["pose"] = STIFF
			q["white"] = hit < _n(&"BUSY_WHITE")
		else:
			var pose := WORKS.duplicate()
			var beat := _works * 7.0 + id
			pose["lead"] = WORKS["lead"] + Vector3(0.0, 0.03 * absf(sin(beat)), 0.05 * sin(beat * 0.6))
			pose["head"] = WORKS["head"] + Vector3(0.0, 0.12 * sin(beat * 0.35), 0.0)
			q["pose"] = pose


func advance(delta: float) -> void:
	if not _run.is_empty() and view.stage.near() < 0.01 and _t >= 0.0:  # the camera is back over the map
		_clear()
	if _run.is_empty() or _over:
		return
	_works += delta
	if _t >= 0.0:
		_t += delta
		for n: int in _bitten:  # it is whole on the board, but not to the eye yet
			view.stage.stickers.own[n] = _bitten[n]
	else:
		_note_bites()
	_put_work()
	var beat := floori(_works * FLICKERS)
	for id: int in _run["us"]:
		var hit: float = _t - _run["hits"][id] if _t >= 0.0 else -1.0
		var at: Vector2 = view.model.corners[_run["saved"][id]]
		_cutters(id, _box_at(id), beat, hit)
		_cable(id)
		_spark(id)
		_arc(id, at, beat, hit)
		if hit >= 0.0 and not _done.has("%d hit" % id):
			_done["%d hit" % id] = true
			view.marks.hits.knock(Vector2(0.6, -0.8), _n(&"BUSY_KNOCK"))
			view.stage.strike(at, _n(&"BUSY_LIGHT"), _blue(), _n(&"STRIKE_FADES"))
			_hide(_run["saved"][id])
			view.stage.props.debris.flash(_world(at, 0.0), _n(&"BUSY_FLASH"), _blue())


## The trap under scout and arc is not seen: who was on it is what this is about. It is there again as the camera leaves.
func _hide(n: int) -> void:
	if _bitten.has(n):
		_bitten[n] = {"key": "hidden" + SMALL, "draw": func(_on: Control, _at: Vector2, _r: float) -> void: pass}
		view.stage.stickers.own[n] = _bitten[n]


## The trap they cut is whole again. It stays small while this is on: who was on it is what this is about.
func _heal() -> void:
	for n: int in _bitten:
		_whole.append(n)
		view.stage.stickers.own[n] = {"key": SMALL, "draw": func(on: Control, at: Vector2, r: float) -> void:
			var kind := _kind_at(n)
			RaidBoardGlyphs.trap_sticker(on, kind, at, r * _n(&"BUSY_SMALL"), view.look.trap_color(kind))}
	_bitten.clear()


## It is as large as every other one again.
func _grow() -> void:
	for n in _whole:
		if String((view.stage.stickers.own.get(n, {}) as Dictionary).get("key", "")) == SMALL:
			view.stage.stickers.own.erase(n)
	_whole.clear()


func _kind_at(n: int) -> String:
	for t: Dictionary in view.marks.frame()["traps"]:
		if int(t["corner"]) == n:
			return t["kind"]
	return "JAM"


func _blue() -> Color:
	return view.look.trap_color("FOAM")


func _world(p: Vector2, high: float) -> Vector3:
	return Vector3(p.x, high * _high(), p.y) * view.look.metre


## A line that is never straight, from `from` to `to` (world): it bends to both sides by up to `wide` (world units), otherwise at every `beat`.
static func jagged(from: Vector3, to: Vector3, wide: float, beat: int, points: int = JAGS) -> PackedVector3Array:
	var out := PackedVector3Array()
	var side := (to - from).cross(Vector3.UP).normalized()
	for k in points:
		var share := k / float(points - 1)
		var off := (RaidBoardEffects.luck(beat * 31 + k * 7) - 0.5) * 2.0 * wide * sin(PI * share)
		out.append(from.lerp(to, share) + side * off + Vector3.UP * absf(off) * 0.4)
	return out


## Line `key` twice: white in the middle of blue.
func _light(key: String, points: PackedVector3Array, wide: float) -> void:
	var eye := view.stage.figures.facing.z
	trails.draw(key + " blue", points, wide * 2.6, _blue(), eye)
	trails.draw(key, points, wide, Palette.STICKER_DIE_CUT, eye, 1)


## Little sparks at its cutters while it works, not all the time.
func _cutters(id: int, at: Vector2, beat: int, hit: float) -> void:
	for i in 2:
		var on := hit < 0.0 and RaidBoardEffects.luck(beat / 2 * 13 + i * 5 + id) < 0.55
		var way := Vector2.RIGHT.rotated(TAU * RaidBoardEffects.luck(beat / 2 + i * 41)) * _high() * 0.28
		var from := _world(at, BOX_MIDDLE)
		_light("cut %d %d" % [id, i], jagged(from, from + Vector3(way.x, _high() * 0.12, way.y) * view.look.metre, _high() * 0.05 * view.look.metre, beat) if on else PackedVector3Array(), _n(&"BUSY_WIDE") * 0.5 * _high() * view.look.metre)


## The current on its way down the cable to the box scout `id` works at.
func _spark(id: int) -> void:
	var pts := PackedVector3Array()
	var ran := _t - _n(&"BUSY_WAITS")
	if _t >= 0.0 and ran > 0.0 and _t < float(_run["hits"][id]) + 0.04:
		var takes := maxf(0.01, float(_run["hits"][id]) - _n(&"BUSY_WAITS"))
		var head := pow(clampf(ran / takes, 0.0, 1.0), 1.3)
		pts = _on_cable(id, head, maxf(0.0, head - _n(&"BUSY_TAIL") / maxf(1.0, _long(_run["way"][id]))))
	_light("spark %d" % id, pts, _n(&"BUSY_WIDE") * 1.8 * _high() * view.look.metre)


## Where the box of the trap stands that `id` cuts: beside it in the picture, on the side the cable comes from.
func _box_at(id: int) -> Vector2:
	var eye := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var right := Vector2(sin(eye), cos(eye))
	var side := _side(id)
	return view.model.corners[_run["saved"][id]] + (right * side * 0.8 + Vector2(cos(eye), -sin(eye)) * 0.25) * _high() * _n(&"BUSY_ASIDE")


## On which side of it in the picture (1 right, -1 left) the box of `id` stands.
func _side(id: int) -> float:
	var eye := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var way: PackedVector2Array = _run["way"][id]
	return 1.0 if (way[0] - way[way.size() - 1]).dot(Vector2(sin(eye), cos(eye))) >= 0.0 else -1.0


## The box with its door open, and the cutters: one between the first of them and the box, one in the hand of who works at the other trap.
func _put_work() -> void:
	var id: int = _run["us"][0]
	var there := _box_at(id)
	var figures := view.stage.figures
	var near := view.stage.near() > 0.5
	var eye := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var out := Vector2(-cos(eye), sin(eye))  # to the camera
	work.box.visible = near
	work.box.mesh = work.boxes[1 if _side(id) > 0.0 else 0]
	work.box.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.y) - BOX_TURN * _side(id)).scaled(Vector3.ONE * _high() * _n(&"BUSY_BOX") * view.look.metre), _world(there, 0.0) + Vector3.UP * RaidBoardFigures.ROAD * view.look.metre)
	var high := _high() * _n(&"BUSY_TOOL") * view.look.metre
	var chest := figures.chest(id)
	work.cutter.visible = false
	if near and chest != Vector3.INF:
		var into := _world(there + out * _high() * _n(&"BUSY_TOOL_FRONT"), BOX_MIDDLE)
		chest += Vector3(out.x, 0.0, out.y) * _high() * _n(&"BUSY_TOOL_FRONT") * view.look.metre  # before its body, not in it
		RaidBoardWork.hold(work.cutter, into + (chest - into).normalized() * high * RaidBoardWork.LONG * 0.95, into, high)
	var by: int = _run.get("by", -1)
	work.second.visible = false
	if near and figures._bodies.has(by) and _t >= 0.0 and _t < float(_run["hits"][id]) + _n(&"BUSY_STIFF"):
		var arm := (figures._bodies[by].get_node("Model/arm") as Node3D).global_transform
		RaidBoardWork.hold(work.second, arm * GRASP, arm * (GRASP + Vector3(0.0, -0.35, 0.3)), high)


## The cable that joins the two traps lies on the road.
func _cable(id: int) -> void:
	if cables.has("cable %d" % id):
		return
	var pts := _on_cable(id, 0.0, 1.0)
	var back := pts.duplicate()
	back.reverse()  # a ribbon is thin at its tail: one from each end
	for q: Array in [["cable %d" % id, pts], ["cable %d back" % id, back]]:
		cables.draw(q[0], q[1], _n(&"BUSY_CABLE") * _high() * view.look.metre, Palette.VINYL_INK, Vector3.UP)


## The cable from share `a` of its length to share `b`, 0 = at the other trap, 1 = in the box; it lies in bends.
func _on_cable(id: int, a: float, b: float) -> PackedVector3Array:
	var way: PackedVector2Array = _run["way"][id]
	var long := _long(way)
	var box := _box_at(id)
	var out := PackedVector3Array()
	for k in CABLE:
		var share := lerpf(a, b, k / float(CABLE - 1))
		var d := long * share
		var side := (RaidBoardMarks.along(way, minf(long, d + 1.0)) - RaidBoardMarks.along(way, maxf(0.0, d - 1.0))).normalized().orthogonal()
		var p := RaidBoardMarks.along(way, d) + side * sin(share * TAU * 1.5) * _high() * 0.16
		out.append(_world(p.lerp(box, smoothstep(0.65, 1.0, share)), LOW))
	return out


## The current jumps from the box into its body, and stays in it.
func _arc(id: int, at: Vector2, beat: int, hit: float) -> void:
	var on := hit >= 0.0 and hit < _n(&"BUSY_STIFF")
	if hit > _n(&"BUSY_ARC"):  # it stands in the air then, and jumps seldom
		beat = floori(hit * JUMPS) * 7
	for i in BRANCHES:
		var pts := PackedVector3Array()
		if on:
			var chest := view.stage.figures.chest(id)
			var body := chest if chest != Vector3.INF else _world(at, BODY)
			var over := Vector3.UP * (i - 1) * _high() * 0.14 * view.look.metre
			pts = jagged(_world(_box_at(id), BOX_MIDDLE + 0.1) + over, body + over * 0.6, _high() * 0.16 * view.look.metre, beat + i * 11)
		_light("arc %d %d" % [id, i], pts, _n(&"BUSY_WIDE") * 1.6 * _high() * view.look.metre)
