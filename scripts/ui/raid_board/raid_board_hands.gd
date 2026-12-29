class_name RaidBoardHands
extends RefCounted
## What the pointer is on, for what is in hand, and the move that makes. It reads the frame's own lists of what is allowed; it knows
## no rules. A move is a Dictionary with `do`: post {sign, site}, trap {kind, corner}, wall {street}, take_back {corner or street},
## drive {from, to}, gate {street}, keep {play}, spring {trap (corner) or feature}, stay {yes}; the view adds pick {id, drop}.

## In hand besides a trap's kind: a roadblock, one that stood somewhere, a person.
const WALL := "WALL"
const DRIVE := "DRIVE"
const POST := "POST"
## What a target is: a corner, a street, a site (index in the raid's `sites`), a street feature (index in `features`), a play (in `keep`).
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
		WALL, DRIVE:
			var e := _street(p)
			if e < 0:
				return NOTHING
			var free := streets(f)
			return target("street", e, free.has(e), String((f.get("no_streets", {}) as Dictionary).get(str(e), "" if held == WALL else "far")))
	var n := _corner(p)
	if n < 0:
		return NOTHING
	return target("corner", n, corners(f).has(n), String((f.get("no_corners", {}) as Dictionary).get(str(n), "")))


## The move a click on `t` makes with what is in hand (empty = none).
func move(t: Dictionary) -> Dictionary:
	if not t["ok"]:
		return {}
	var id := int(t["id"])
	match held:
		POST:
			return {"do": "post", "sign": person, "site": id}
		WALL:
			return {"do": "wall", "street": id}
		DRIVE:
			return {"do": "drive", "from": from, "to": id}
		"":
			return t.get("move", {})
	return {"do": "trap", "kind": held, "corner": id}


## The corners a trap may go on now.
static func corners(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for n: float in f["slots"]:
		out.append(int(n))
	return out


## The streets the roadblock in hand may go on now.
func streets(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var from_list: Array = f["open_streets"]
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
	if f["phase"] == "keep":
		var plays: Array = f["keep"]
		for i in plays.size():
			if _marks.play_pixel(i).distance_to(p) < _reach() * CATCH:
				return _with(target("play", i), {"do": "keep", "play": i})
		return NOTHING
	var n := _corner(p)
	for q: Dictionary in f["reaches"]:
		if q.has("trap") and int(q["trap"]) == n:
			return _with(target("corner", n, true, "", q["us"]), {"do": "spring", "trap": n})
	var i := _feature(p)
	for q: Dictionary in f["reaches"]:
		if q.has("feature") and int(q["feature"]) == i:
			return _with(target("feature", i, true, "", q["us"]), {"do": "spring", "feature": i})
	var placed: Dictionary = f.get("placed", {})
	if f["phase"] == "plan" and n >= 0 and (placed.get("traps", []) as Array).has(float(n)):
		return _with(target("corner", n), {"do": "take_back", "corner": n})
	var e := _street(p)
	if e < 0:
		return NOTHING
	for g: Dictionary in f["gates"]:
		if (g["streets"] as Array).has(float(e)):
			return _with(target("street", e, g["may"], "" if g["may"] else "used"), {"do": "gate", "street": e})
	if f["phase"] == "plan" and (placed.get("roadblocks", []) as Array).has(float(e)):
		return _with(target("street", e), {"do": "take_back", "street": e})
	for q: Array in f.get("moves", []):
		if int(q[0]) == e:
			return _with(target("street", e), {"do": "lift", "street": e})
	return NOTHING


static func _with(t: Dictionary, m: Dictionary) -> Dictionary:
	t["move"] = m
	return t


func _site(f: Dictionary, p: Vector2) -> Dictionary:
	var data := _marks.model.data
	for q: Dictionary in data["places"]:
		var i := int(q["site"])
		if _marks.site_pixel(i).distance_to(p) < _marks.look.site_px * CATCH * _marks.k():
			return target("site", i, f["phase"] == "crew" or f["phase"] == "plan")
	return NOTHING


func _reach() -> float:
	return _marks.look.trap_px * _marks.k()


func _corner(p: Vector2) -> int:
	return _marks.corner_at(p)


func _feature(p: Vector2) -> int:
	var l: Array = _marks.model.data["features"]
	for i in l.size():
		if _marks.stage.pixel(_marks.model.middle(int(l[i]["street"]))[0]).distance_to(p) < _reach() * CATCH:
			return i
	return -1


## The street nearest to pixel `p`: by its middle, where its roadblock stands.
func _street(p: Vector2) -> int:
	var best := -1
	var most := _reach() * CATCH_STREET
	for e in (_marks.model.data["streets"] as Array).size():
		var d := _marks.stage.pixel(_marks.model.middle(e)[0]).distance_to(p)
		if d < most:
			most = d
			best = e
	return best
