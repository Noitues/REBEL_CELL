class_name RaidBoardHands
extends RefCounted
## What the pointer is on, for what is in hand, and the move that makes. It reads the frame's own lists of what is allowed; it knows
## no rules. A move is a Dictionary with `do`: post {sign, site}, trap {kind, corner}, wall {street}, take_back {corner or street},
## drive {from, to}, gate {street}, keep {play}, spring {trap (corner) or feature}, stay {yes}, double {corner},
## wire {corner}, container {street, off (the roadblock that goes for it, -1 = none)}, reroute {from, to}, again {corner}, aim {corner, to}; the view adds
## pick {id, drop} and burn {card}. Two that need a second click stay in the view: instead {street} and from {corner}.

## In hand besides a trap's kind: a roadblock, one that stood somewhere, a person.
const WALL := "WALL"
const DRIVE := "DRIVE"
const POST := "POST"
## DOUBLE UP and TRIPWIRES go on a trap; a container of the FREIGHT YARD on a street; REROUTE takes a trap (`from`) elsewhere.
const DOUBLE := "DOUBLE"
const WIRE := "WIRE"
const YARD := "YARD"
const REROUTE := "REROUTE"
## Why a trap may not go on a corner that is free (RaidBLaying.corners_by_kind).
const NONE_LEFT := "none"
## What a target is: a corner, a street, a site (index in the raid's `sites`), a street feature (index in `features`), a play (in `keep`), a side street (its street).
const NOTHING := {"what": "", "id": -1, "ok": false, "why": "", "us": []}
## How far (in trap stickers) the pointer catches a corner or a feature, and a street.
const CATCH := 1.6
const CATCH_STREET := 1.9

var held := ""
## The roadblock that is driven elsewhere (its street), or who goes to a post.
var from := -1
var person := ""
var _marks: RaidBoardMarks


func _init(p_marks: RaidBoardMarks) -> void:
	_marks = p_marks


func hold(what: String, p_from: int = -1, p_person: String = "") -> void:
	held = what
	from = p_from
	person = p_person


static func target(what: String, id: int, ok: bool = true, why: String = "", us: Array = []) -> Dictionary:
	return {"what": what, "id": id, "ok": ok, "why": why, "us": us}


## What screen pixel `p` is on, for what is in hand.
func aim(p: Vector2) -> Dictionary:
	var f := _marks.frame()
	if f.is_empty():
		return NOTHING
	match held:
		"":
			return _touch(f, p)
		POST:
			return _site(f, p)
		YARD:
			var e := _street(p)
			return NOTHING if e < 0 else target("street", e, streets(f).has(e))
		DOUBLE, WIRE, REROUTE:
			var at := _corner(p)
			return NOTHING if at < 0 else target("corner", at, corners(f).has(at))
		WALL, DRIVE:
			var e := _street(p)
			if e < 0:
				return NOTHING
			var free := streets(f)
			if held == WALL and not free.has(e) and _placed(f, "roadblocks", e):
				return _with(target("street", e), {"do": "take_back", "street": e})
			return target("street", e, free.has(e), String((f.get("no_streets", {}) as Dictionary).get(str(e), "" if held == WALL else "far")))
	var n := _corner(p)
	if n < 0:
		return _side(f, p)
	if _placed(f, "traps", n):
		return _with(target("corner", n), {"do": "take_back", "corner": n})
	var why := String((f.get("no_corners", {}) as Dictionary).get(str(n), ""))
	return target("corner", n, corners(f).has(n), NONE_LEFT if why == "" and f.has("trap_corners") else why)


## The move a click on `t` makes with what is in hand (empty = none).
func move(t: Dictionary) -> Dictionary:
	if not t["ok"] and t["why"] != NONE_LEFT:  # that one the rules answer in words: whose streets these are
		return {}
	if t.has("move"):  # what lies there answers, not what is in hand
		return t["move"]
	var id := int(t["id"])
	match held:
		POST:
			return {"do": "post", "sign": person, "site": id}
		WALL:
			return {"do": "wall", "street": id}
		DRIVE:
			return {"do": "drive", "from": from, "to": id}
		DOUBLE:
			return {"do": "double", "corner": id}
		WIRE:
			return {"do": "wire", "corner": id}
		YARD:
			if from >= 0:
				return {"do": "container", "street": from, "off": id}
			return {"do": "container", "street": id, "off": -1} if _opens(_marks.frame(), id).is_empty() else {"do": "instead", "street": id}
		REROUTE:
			return {"do": "reroute", "from": from, "to": id} if from >= 0 else {"do": "from", "corner": id}
	return {"do": "trap", "kind": held, "corner": id} if held != "" else {}


## What frame `f` says of the extra piece `what` ("double", "wire", "yard", "reroute", "again", "cards"); null when it says nothing.
static func extra(f: Dictionary, what: String) -> Variant:
	return (f.get("extras", {}) as Dictionary).get(what)


## The corners what is in hand may go on now.
func corners(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var list := trap_corners(f, held)
	match held:
		DOUBLE:
			list = extra(f, "double")["corners"]
		WIRE:
			list = extra(f, "wire")["corners"]
		REROUTE:
			list = []
			for q: Array in extra(f, "reroute")["from"]:
				if from < 0:
					list.append(q[0])
				elif int(q[0]) == from:
					list = q[1]
	for n: float in list:
		out.append(int(n))
	return out


## The corners a trap of `kind` may go on in frame `f`. Where that differs from kind to kind the frame says it (RaidBLaying.corners_by_kind).
static func trap_corners(f: Dictionary, kind: String) -> Array:
	return (f["trap_corners"] as Dictionary).get(kind, []) if f.has("trap_corners") else f["slots"]


## Whether the card of `kind` (WALL or a trap) can be taken up in frame `f`. While they walk the MARKET throws a roadblock that is not in the stock.
static func may_take(f: Dictionary, kind: String) -> bool:
	if not f["phase"] in ["plan", "run"]:
		return false
	if kind != WALL:
		return has_trap(f, kind)
	return not f["used_up"]["roadblock"] and (f["phase"] == "run" or int(f["stock"]["roadblocks"]) > 0)  # while they walk the MARKET throws one that is in no stock


## How many of `kind` (WALL or a trap) its card says. A card that can be taken up never says 0: the MARKET throws a roadblock that is in no stock,
## and with none of a kind left the RADIO MAST still gives one of its free ones. Not how many those are: they are for all kinds together, their own cards
## say it (RaidBoardMastCards).
static func count(f: Dictionary, kind: String) -> int:
	var stock: Dictionary = f["stock"]
	var n := int(stock["roadblocks"]) if kind == WALL else int((stock["traps"] as Dictionary).get(kind, 0))
	if n > 0 or not may_take(f, kind):
		return n
	return 1


## Whether a trap of `kind` can be laid at all now.
static func has_trap(f: Dictionary, kind: String) -> bool:
	if f.has("trap_corners"):
		return not trap_corners(f, kind).is_empty()
	return int((f["stock"]["traps"] as Dictionary).get(kind, 0)) > 0 and not f["used_up"]["trap"]


## The roadblocks one of which has to go for a container on street `e` (none = it may just drop).
static func _opens(f: Dictionary, e: int) -> Array:
	for q: Array in extra(f, "yard")["instead"]:
		if int(q[0]) == e:
			return q[1]
	return []


## The streets what is in hand may go on now.
func streets(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var from_list: Array = f["open_streets"]
	if held == YARD:
		from_list = extra(f, "yard")["streets"] if from < 0 else _opens(f, from)
	if held == DRIVE:
		from_list = []
		for q: Array in f.get("moves", []):
			if int(q[0]) == from:
				from_list = q[1]
	for e: float in from_list:
		out.append(int(e))
	return out


## Where the work that a play `q` leaves goes, as a target.
static func keep_target(q: Dictionary) -> Dictionary:
	return target("corner", int(q["corner"])) if int(q["corner"]) >= 0 else target("street", int(q["street"]))


## With an empty hand: a piece that would catch somebody is sprung, a new one is taken back, a roadblock is picked up, a gate moves.
func _touch(f: Dictionary, p: Vector2) -> Dictionary:
	if f["phase"] == "keep" and _marks.own_plays:
		var plays: Array = f["keep"]
		for i in plays.size():
			if _marks.play_pixel(i).distance_to(p) < _reach() * CATCH:
				return _with(target("play", i), {"do": "keep", "play": i})
		return NOTHING
	var n := _corner(p)
	for q: Dictionary in f["reaches"]:
		if q.has("trap") and int(q["trap"]) == n:
			return _with(target("corner", n, true, "", q["us"]), {"do": "spring", "trap": n})
	for q: Array in again(f):
		if int(q[0]) == n:
			return _with(target("corner", n), {"do": "again", "corner": n})
	var side := _side(f, p) if _marks.kind_at(n) == "" else NOTHING
	if side["ok"]:
		return side
	var i := _feature(p)
	for q: Dictionary in f["reaches"]:
		if q.has("feature") and int(q["feature"]) == i:
			return _with(target("feature", i, true, "", q["us"]), {"do": "spring", "feature": i})
	if _placed(f, "traps", n):
		return _with(target("corner", n), {"do": "take_back", "corner": n})
	var e := _street(p)
	if e < 0:
		return NOTHING
	for g: Dictionary in f["gates"]:
		if (g["streets"] as Array).has(float(e)):
			return _with(target("street", e, g["may"], "" if g["may"] else "used"), {"do": "gate", "street": e})
	if _placed(f, "roadblocks", e):
		return _with(target("street", e), {"do": "take_back", "street": e})
	for q: Array in f.get("moves", []):
		if int(q[0]) == e:
			return _with(target("street", e), {"do": "lift", "street": e})
	return NOTHING


## Whether what lies on `id` was put there this round and comes back with a click. `what`: "traps" or "roadblocks".
static func _placed(f: Dictionary, what: String, id: int) -> bool:
	return f["phase"] == "plan" and id >= 0 and ((f.get("placed", {}) as Dictionary).get(what, []) as Array).has(float(id))


## The sprung traps that can be set again now, as [corner, kind].
static func again(f: Dictionary) -> Array:
	var l: Variant = extra(f, "again")
	return l if l is Array else []


static func _with(t: Dictionary, m: Dictionary) -> Dictionary:
	t["move"] = m
	return t


## The side street whose sign is under `p`, for the FALSE ORDERS of a GHOST.
func _side(f: Dictionary, p: Vector2) -> Dictionary:
	var q := _marks.sides.at(f, p)
	return NOTHING if q.is_empty() else _with(target("side", q["street"]), {"do": "aim", "corner": q["corner"], "to": q["to"]})


func _site(f: Dictionary, p: Vector2) -> Dictionary:
	var data := _marks.model.data
	for q: Dictionary in data["places"]:
		var i := int(q["site"])
		if _marks.site_pixel(i).distance_to(p) < _marks.site_r(i) * CATCH:
			return target("site", i, f["phase"] == "crew" or f["phase"] == "plan")
	return NOTHING


func _reach() -> float:
	return _marks.look.trap_px * _marks.k()


func _corner(p: Vector2) -> int:
	return _marks.corner_at(p)


func _feature(p: Vector2) -> int:
	var l: Array = _marks.model.data["features"]
	for i in l.size():
		if _marks.feature_at(i).distance_to(p) < _reach() * CATCH:
			return i
	return -1


## The street nearest to pixel `p`: by its middle, where its roadblock stands.
func _street(p: Vector2) -> int:
	return _marks.bars().nearest(p, _reach() * CATCH_STREET)
