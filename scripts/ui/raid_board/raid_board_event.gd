class_name RaidBoardEvent
extends RefCounted
## What of a frame is an event: whether the camera goes down for it, which cue list it plays, what the camera frames, and who has priority when
## several things happen at once. Rules only, no node and no camera: the view asks, and does it.

## A combo's close look may be this much wider: it is about more than one of them.
const COMBO_ROOM := 1.35
## A crowd that turns round is seen from so much further off than others: its circle stays under the bar.
const CROWD_ROOM := 1.15
## The close look aims so far (metres) above what it is about, as the turn bar covers the top of the picture.
const UNDER_BAR := 14.0

var look: RaidBoardLookData
var _model: RaidBoardModel
var _stands_at: Callable


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look


## A raid begins. `stands_at` (city point, corner) says where one who stands there is seen: next to the highway, not under it.
func open(p_model: RaidBoardModel, stands_at: Callable) -> void:
	_model = p_model
	_stands_at = stands_at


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


## The camera goes in only for the first trap of a turn and for combos (designer 2026-12-29), so it stays an event.
static func wants_close_look(now: Dictionary, seen_round: int) -> bool:
	return int(now["round"]) != seen_round or not (now["combos"] as Array).is_empty()


## The list of an event: that of its combo's name, else of the trap's kind when it caught somebody, else the one of any trap.
func list_of(before: Dictionary, now: Dictionary, sprung: int) -> StringName:
	if sprung < 0 or is_jam(now, sprung):
		return &"TRAP"
	for c: Dictionary in now["combos"]:
		if String(c["word"]) != "":
			return StringName(c["word"]) if look.has_list(StringName(c["word"])) and not caught_in(_model, before, now).is_empty() else &"TRAP"
	for t: Dictionary in before["traps"]:
		if int(t["corner"]) == sprung and look.has_list(StringName(t["kind"])) and not caught_in(_model, before, now).is_empty():
			return StringName(t["kind"])
	return &"TRAP"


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
		for c: Dictionary in now["combos"]:
			if String(c["word"]) != "":
				for id: Variant in c["us"]:
					named[int(id)] = true
		var met: Array[Array] = []  # [how much it matters, metres away, id, where]
		for u: Dictionary in now["units"]:
			if not u["out"] and int(u["corner"]) >= 0:
				var there: Vector2 = _stands_at.call(_model.corners[int(u["corner"])], int(u["corner"]))  # where it will be seen
				var caught: bool = int(u["hold"]) > 0 or int(u["back"]) > 0 or u["dark"]
				met.append([0 if named.has(int(u["id"])) else (1 if caught else 2), there.distance_to(at), int(u["id"]), there])
		met.sort()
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
