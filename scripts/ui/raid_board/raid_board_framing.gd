class_name RaidBoardFraming
extends RefCounted
## What the picture from above is about, and how the camera gets there: while the player plans, the site, their ways and our people and pieces; while they
## walk, them, the ways they still have and the site. It draws nearer slowly as they come, and stays where it is as long as that is good enough. The
## player can have the whole raid instead (`whole`).

## The player wants to see all of it, until they turn the wheel back.
var whole := false
var _look: RaidBoardLookData
var _stage: RaidBoardStage
var _from: Array = []
var _to: Array = []
var _t := 1.0


func _init(look: RaidBoardLookData, stage: RaidBoardStage) -> void:
	_look = look
	_stage = stage


## The picture for frame `f` of `model`; `to_come`: the groups that are still to come and that the player knows of. `jump`: at once.
func heed(model: RaidBoardModel, f: Dictionary, to_come: Array, jump: bool) -> void:
	var all: bool = whole or f["phase"] == "crew"  # they can be sent to every place of the raid
	var want: Array = _stage.whole() if all else _stage.framed(points(model, f, to_come))
	if not jump and not all and _stage.holds(points(model, f, to_come), _goal()) and float(want[1]) > float(_goal()[1]) * (1.0 - _look.frame_slack):
		return
	if want == _goal():
		return
	_from = _stage.home()
	_to = want
	_t = 0.0
	if jump or Settings.reduce_motion:
		finish()


## Moves on by `delta` seconds; whether the picture has changed.
func advance(delta: float) -> bool:
	if _t >= 1.0:
		return false
	_t = minf(1.0, _t + delta / _look.frame_seconds)
	var s := smoothstep(0.0, 1.0, _t)
	_stage.set_home((_from[0] as Vector3).lerp(_to[0], s), lerpf(_from[1], _to[1], s))
	return true


func finish() -> void:
	if _t < 1.0:
		_t = 1.0
		_stage.set_home(_to[0], _to[1])


func moves() -> bool:
	return _t < 1.0


func _goal() -> Array:
	return _to if _t < 1.0 else _stage.home()


## The city points the picture for frame `f` has to hold.
static func points(model: RaidBoardModel, f: Dictionary, to_come: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in (model.data["targets"] as Array).size():
		out.append(model.target_at(i))
	for way: Array in f["routes"]:
		out.append_array(model.path(way))
	for u: Dictionary in f["units"]:
		if not u["out"] and int(u["corner"]) >= 0:
			out.append(model.corners[int(u["corner"])])
	for g: int in to_come:
		out.append(model.corners[int(model.data["joins"][g - 1])])
	for q: Dictionary in f.get("keep", []):  # where what may stay lies
		out.append(model.corners[int(q["corner"])] if int(q["corner"]) >= 0 else model.middle(int(q["street"]))[0])
	if f["phase"] != "run":
		for t: Dictionary in f["traps"]:
			out.append(model.corners[int(t["corner"])])
		var streets := PencilShapes.bounds(model.corners)
		for site: Dictionary in model.data["sites"]:  # our HQ keeps out from under the panels
			if site["kind"] == RaidBoardHouse.HQ and streets.has_point(Vector2(site["x"], site["y"])):
				out.append(Vector2(site["x"], site["y"]))
		for post: Array in f["posts"]:
			var site: Dictionary = model.data["sites"][int(post[1])]
			var at := Vector2(site["x"], site["y"])
			if streets.has_point(at):
				out.append(at)
	return out
