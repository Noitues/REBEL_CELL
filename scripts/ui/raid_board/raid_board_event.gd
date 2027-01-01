class_name RaidBoardEvent
extends RefCounted
## What of a frame is an event: whether the camera goes down for it, which cue list it plays, what the camera frames, and who has priority when
## several things happen at once. Rules only, no node and no camera: the view asks, and does it.

## Something was shown for the first time in this campaign; `all`: what it has seen by now.
signal learned(all: Array[String])

## A combo's close look may be this much wider: it is about more than one of them.
## A list of this end is for a container that puts out only those who stand streets away.
const FAR := "_FAR"
const COMBO_ROOM := 1.35
## A crowd that turns round is seen from so much further off than others: its circle stays under the bar.
const CROWD_ROOM := 1.15
## The close look aims so far (metres) above what it is about, as the turn bar covers the top of the picture.
const UNDER_BAR := 14.0

const NAME := &"NAME"
const TRAP := &"TRAP"
const WALL := &"WALL"
const BOX := &"BOX"
const CARD := &"CARD"
## The first time in a campaign; later; the same name again in one raid, on the map.
enum Length {FIRST, LATER, AGAIN}

var look: RaidBoardLookData
## What this campaign has shown by now (names and kinds of traps): it comes from the save with `open`, and goes back there.
var seen: Array[String] = []
## Labs: every event has this length (-1: as the rules say).
var force := -1
## Labs: nothing is an event, all is seen from the map.
var off := false
var _told: Dictionary = {}  # the names this raid has shown
var _spent := -1  # the turn that has had its close look
var _model: RaidBoardModel
var _stands_at: Callable


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look


## A raid begins. `stands_at` (city point, corner) says where one who stands there is seen: next to the highway, not under it. `p_seen`: what
## this campaign has shown before.
func open(p_model: RaidBoardModel, stands_at: Callable, p_seen: Array = []) -> void:
	_model = p_model
	_stands_at = stands_at
	seen.assign(p_seen)
	_told.clear()
	_spent = -1


## The corner of the trap that was sprung between frames `before` and `now`, or -1.
static func sprung_corner(before: Dictionary, now: Dictionary) -> int:
	if before.is_empty() or now["did"] != "trap_sprung":
		return -1
	var left := {}
	for t: Dictionary in now["traps"]:
		left[int(t["corner"])] = true
	for t: Dictionary in before["traps"]:
		if not left.has(int(t["corner"])):
			return int(t["corner"])
	return -1


## The combos of frame `now` that have a name, in the order they go before each other (look.name_order; of two not in it the first told).
static func names(p_look: RaidBoardLookData, now: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for name: StringName in p_look.name_order:
		out.append_array((now["combos"] as Array).filter(func(c: Dictionary) -> bool: return String(c["word"]) == name))
	out.append_array((now["combos"] as Array).filter(func(c: Dictionary) -> bool: return String(c["word"]) != "" and not p_look.name_order.has(StringName(c["word"]))))
	return out


## What frame `now` is about, as it follows on `before`; empty when it is a plain step. what: NAME, TRAP, WALL, BOX or CARD; name: the combo's, or the
## trap's kind; length: FIRST in a campaign, LATER, AGAIN in this raid; dives: whether the camera goes down for it; list: the cue list; trap: the
## corner whose trap went off, -1; corner: that, or the one a combo is at; street: that of the container or the wall, -1; place: where it is; cause: what did it.
## A named combo goes before everything. A trap that catches nobody has the camera only the first time. Without a name only the first trap or broken wall of a turn has the camera, and none after a name; the last event of a raid always has it.
## A burned card has it once a raid, and only FALSE ALARM: those it turns are worth a look (RaidBoardAlarm).
func of(before: Dictionary, now: Dictionary) -> Dictionary:
	if off or before.is_empty() or _model == null:
		return {}
	if now["did"] == "burned":
		return _of_card(before, now)
	var trap := sprung_corner(before, now)
	var street := RaidBoardMarks.fresh_box(before, now)
	var named := names(look, now)
	var q := {"what": NAME, "name": &"", "length": Length.FIRST, "dives": true, "list": &"TRAP", "trap": trap, "corner": trap, "street": street, "place": Vector2.ZERO, "cause": Vector2.ZERO}
	var wall := {}
	for hit in RaidBoardHits.between(before, now):
		if hit["kind"] == "WALL" and wall.is_empty():
			wall = hit
	if not named.is_empty():
		var c := named[0]
		q["name"] = StringName(c["word"])
		q["length"] = Length.AGAIN if _told.has(q["name"]) else (Length.LATER if seen.has(String(q["name"])) else Length.FIRST)
		if street < 0:
			q["street"] = int(c["street"])
		if trap < 0 and int(q["street"]) < 0:
			q["corner"] = int(c["corner"])
		if street >= 0:
			q["place"] = RaidBoardDrops.spot(_model, street, look.number(&"DROP_IN"))
		elif trap >= 0:
			q["place"] = _model.corners[trap]
		else:
			q["place"] = _model.middle(int(q["street"]))[0] if int(q["street"]) >= 0 else _model.corners[int(c["corner"])]
	elif trap >= 0:
		q["what"] = TRAP
		for t: Dictionary in before["traps"]:
			if int(t["corner"]) == trap:
				q["name"] = StringName(t["kind"])
		q["place"] = _model.corners[trap]
	elif not wall.is_empty():
		q["what"] = WALL
		q["name"] = &"WALL"
		q["street"] = int(wall["street"])
		q["place"] = _model.middle(int(wall["street"]))[0]
	elif street >= 0 and not (now["combos"] as Array).is_empty():
		q["what"] = BOX
		q["place"] = RaidBoardDrops.spot(_model, street, look.number(&"DROP_IN"))
	else:
		return {}
	if q["what"] in [TRAP, WALL]:
		q["length"] = Length.LATER if seen.has(String(q["name"])) else Length.FIRST
	q["cause"] = _model.corners[trap] if trap >= 0 else q["place"]
	if q["what"] == WALL:
		q["cause"] = _from_where(before, int(q["street"]))
	if now["phase"] == "done" and q["length"] == Length.AGAIN:
		q["length"] = Length.LATER  # what decides the raid is seen from close
	if force >= 0 and q["what"] != BOX:
		q["length"] = force
	q["dives"] = q["length"] != Length.AGAIN and (q["what"] == NAME or _spent != int(now["round"]) or now["phase"] == "done")
	if q["what"] == TRAP and (RaidBoardShy.who(_model, before, trap, 1).is_empty() if q["name"] == RaidBoardShy.KIND else not _has_somebody(q, now)):
		q["dives"] = false  # nobody to look at; a fire's people are those who come to it
	if q["what"] == TRAP and q["name"] == &"DARK" and _far_from(before, now, trap) > look.number(&"BOX_NEAR"):
		q["dives"] = false  # no picture has both the power box and one it takes the light from: that is told on the map
	q["list"] = _list_of(q, before, now)
	if String(q["list"]).ends_with(FAR) and not RaidBoardDrops.fits(_model, street, look.number(&"DROP_IN"), look.number(&"DROP_FITS")):
		q["dives"] = false  # no picture from close shows both what falls and whom it hits: the map does
		q["list"] = &"AGAIN"
	return q


## The same for a burned card.
func _of_card(before: Dictionary, now: Dictionary) -> Dictionary:
	var us := RaidBoardAlarm.group(before, now)
	if us.is_empty() or _told.has(RaidBoardAlarm.WORD):
		return {}
	var n := int(RaidBoardRams.unit_of(now, us[0])["corner"])
	return {"what": CARD, "name": RaidBoardAlarm.WORD, "length": Length.FIRST, "dives": true, "list": RaidBoardAlarm.WORD, "trap": -1, "corner": n, "street": -1, "place": _model.corners[n], "cause": _model.corners[n]}


## Whether somebody stands in the close picture of event `q`.
func _has_somebody(q: Dictionary, now: Dictionary) -> bool:
	var box := room(q, now)
	return (now["units"] as Array).any(func(u: Dictionary) -> bool:
		return not u["out"] and int(u["corner"]) >= 0 and box.has_point(_stands_at.call(_model.corners[int(u["corner"])], int(u["corner"]))))


## How far (metres) the nearest that the trap at corner `n` gets stands from it; 0 when it gets nobody.
func _far_from(before: Dictionary, now: Dictionary, n: int) -> float:
	var ids := caught_in(_model, before, now)
	return 0.0 if ids.is_empty() else _model.corners[int(RaidBoardRams.unit_of(now, ids[0])["corner"])].distance_to(_model.corners[n])


## Where the truck comes from that rams street `e` in frame `f`: half way from its corner to the wall.
func _from_where(f: Dictionary, e: int) -> Vector2:
	for u: Dictionary in f["units"]:
		if int(u["smash"]) == e and int(u["corner"]) >= 0:
			return _model.corners[int(u["corner"])].lerp(_model.middle(e)[0], 0.5)
	return _model.middle(e)[0]


## Event `q` of frame `now` is shown: it counts from now on.
func took(q: Dictionary, now: Dictionary) -> void:
	if q["what"] in [NAME, CARD]:
		_told[q["name"]] = true
	if q["what"] != CARD and (q["dives"] or q["what"] == NAME):
		_spent = int(now["round"])
	learn(String(q["name"]))


## `what` has been shown in this campaign from now on.
func learn(what: String) -> void:
	if what != "" and not seen.has(what):
		seen.append(what)
		learned.emit(seen.duplicate())


## A raid that was left goes on after `frames`: the names they had are names this raid has shown.
func tell_again(frames: Array) -> void:
	for f: Dictionary in frames:
		var named := names(look, f)
		if not named.is_empty():
			_told[StringName(named[0]["word"])] = true


## The cue list of event `q`: NAME, NAME_LATER or NAME_AGAIN (the longer one when there is no shorter), KIND_ALONE for a trap that catches nobody, TRAP for what has none of its own.
func _list_of(q: Dictionary, before: Dictionary, now: Dictionary) -> StringName:
	var own: StringName = q["name"]
	if q["length"] == Length.AGAIN:
		return StringName(own + "_AGAIN") if look.has_list(StringName(own + "_AGAIN")) else &"AGAIN"
	if q["what"] == TRAP and caught_in(_model, before, now).is_empty():
		own = StringName(own + "_ALONE")  # nobody to look at
	if q["what"] == NAME and int(q["street"]) >= 0 and look.has_list(StringName(own + FAR)) and RaidBoardDrops.under(_model, int(q["street"])).is_empty():
		own = StringName(own + FAR)  # all it hits stand streets away
	if q["length"] == Length.LATER and look.has_list(StringName(own + "_LATER")):
		return StringName(own + "_LATER")
	return own if look.has_list(own) else &"TRAP"


## The units (ids) that frame `now` holds, sends back or puts in the dark and frame `before` did not: the nearest to what did it first.
static func caught_in(p_model: RaidBoardModel, before: Dictionary, now: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if before.is_empty():
		return out
	var far := {}
	for q in RaidBoardHits.between(before, now):
		if int(q["corner"]) < 0:
			continue
		for u: Dictionary in now["units"]:
			var id := int(u["id"])
			if (q["us"] as Array).has(id) and int(u["corner"]) >= 0:
				far[id] = minf(far.get(id, INF), p_model.corners[int(u["corner"])].distance_to(p_model.corners[int(q["corner"])]))
				if not out.has(id):
					out.append(id)
	out.sort_custom(func(a: int, b: int) -> bool: return a < b if is_equal_approx(far[a], far[b]) else far[a] < far[b])
	return out


## Whether the trap sprung at corner `n` jams it with traffic.
static func is_jam(now: Dictionary, n: int) -> bool:
	return n >= 0 and (now["jams"] as Array).any(func(z: Dictionary) -> bool: return int(z["at"]) == n)


## What a close look at the event at city point `at` shows (metres): the place and whom it meets, never the place alone. The units of a
## named combo come first, else the nearest one it caught, else the nearest one there is; more of them, and the reach of the trap of corner
## `n` in a combo, as long as the look stays close. Under a container (`n` = -1) lie the units it met: the place says it all.
func area(now: Dictionary, at: Vector2, n: int) -> Rect2:
	var box := Rect2(at, Vector2.ZERO)
	var most := look.event_most
	if n >= 0:
		var named := {}
		for c in names(look, now).slice(0, 1):
			for id: Variant in c["us"]:
				named[int(id)] = true
		var met: Array[Array] = []  # [how much it matters, metres away, id, where]
		for u: Dictionary in now["units"]:
			if not u["out"] and int(u["corner"]) >= 0:
				var there: Vector2 = _stands_at.call(_model.corners[int(u["corner"])], int(u["corner"]))  # where it will be seen
				var caught: bool = int(u["hold"]) > 0 or int(u["back"]) > 0 or u["dark"]
				met.append([0 if named.has(int(u["id"])) else (1 if caught else 2), there.distance_to(at), int(u["id"]), there])
		met.sort_custom(func(a: Array, b: Array) -> bool:
			if int(a[0]) != int(b[0]):
				return int(a[0]) < int(b[0])
			return float(a[1]) < float(b[1]) if float(a[1]) != float(b[1]) else int(a[2]) < int(b[2]))
		if (now["units"] as Array).any(func(u: Dictionary) -> bool: return named.has(int(u["id"])) and int(u["back"]) > 0):
			return _roomy(_crowd_area(now), look.close_least * CROWD_ROOM)
		var jam := (now["jams"] as Array).any(func(z: Dictionary) -> bool: return int(z["at"]) == n) and named.is_empty()  # there the traffic is what happens
		if jam:
			most = look.close_most
		elif not met.is_empty() and int(met[0][0]) < 2:  # whom it caught, then the place itself if it is near enough
			box = Rect2(met[0][3], Vector2.ZERO)
		for q in (met.slice(0, 1) if not jam else [] as Array[Array]) + met.filter(func(m: Array) -> bool: return int(m[0]) == 0) + [[0, 0, 0, at]] + met.filter(func(m: Array) -> bool: return int(m[0]) == 1):
			box = _with(box, q[3], most if int(q[0]) != 1 else (look.close_most if named.is_empty() else most * COMBO_ROOM))
		for z: Dictionary in ((now["foams"] as Array) + (now["fires"] as Array)) if not (now["combos"] as Array).is_empty() else []:
			if int(z["at"]) == n:
				for c: float in z["area"]:
					box = _with(box, _model.corners[int(c)], look.close_most)
	return _roomy(box, look.close_least if n >= 0 else look.drop_least)


## Where the most of those who turn round can be seen as one crowd (metres).
func _crowd_area(now: Dictionary) -> Rect2:
	var at := PackedVector2Array()
	for u: Dictionary in now["units"]:
		if int(u["back"]) > 0 and not u["out"] and int(u["corner"]) >= 0:
			at.append(_stands_at.call(_model.corners[int(u["corner"])], int(u["corner"])))
	var best := Rect2()
	var seen := 0
	for first in at:
		var box := Rect2(first, Vector2.ZERO)
		var near := Array(at)
		near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(first) < b.distance_squared_to(first))
		for p: Vector2 in near:
			box = _with(box, p, look.turn_most)
		var n := near.filter(func(p: Vector2) -> bool: return box.grow(0.1).has_point(p)).size()
		if n > seen:
			seen = n
			best = box
	return best


## `box` with room round it, and never smaller than `least`.
func _roomy(box: Rect2, least: Vector2 = look.close_least) -> Rect2:
	box = Rect2(box.position - look.close_grow, box.size + look.close_grow * 2.0)
	var more := (least - box.size).max(Vector2.ZERO)
	box = Rect2(box.position - more * 0.5, box.size + more)
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	return Rect2(box.position + Vector2(-cos(yaw), sin(yaw)) * -UNDER_BAR, box.size)  # a little further up the picture is seen: nobody stands behind the turn bar


## `box` with point `p` in it, or as it was if it would be larger than `most`.
static func _with(box: Rect2, p: Vector2, most: Vector2) -> Rect2:
	var wide := box.expand(p)
	return wide if wide.size.x <= most.x and wide.size.y <= most.y else box


## The part of the city (metres) event `q` of frame `now` is looked at in.
func room(q: Dictionary, now: Dictionary) -> Rect2:
	if q["what"] == WALL:
		return Rect2((q["place"] as Vector2) - look.ram_look * 0.5, look.ram_look)
	return area(now, q["place"], int(q["corner"]))
