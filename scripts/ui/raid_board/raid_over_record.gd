class_name RaidOverRecord
extends RefCounted
## What the raid hands to the city when its board is left; the city reads nothing else of it (docs/storyboards/raid/group_4_endings.md,
## "HAND-OVER TO THE CITY"). Made once, never changed.

enum Mark { NONE, CROSS, LOOP }

## The camera on the last frame: {centre: city metres, wide: metres across the picture, yaw, pitch: degrees}.
var pose: Dictionary = {}
## One for each site they went for: {id, name, at: city metres, kind: Mark, half: half its size on the last frame, px at 1280x720; under: the city
## point its middle covers there}.
var marks: Array[Dictionary] = []
## The same sites: {id, name, taken, burned}, as the raid's result has them. taken: lost to us; burned: its blocks are nobody's
## ground now (false: the corp's). How much was found is another matter: whether all burned say the mark (LOOP) and `embers`.
var places: Array[Dictionary] = []
var holds := false
## Who is lost: {who, gone}: caught, or stayed behind.
var people: Array[Dictionary] = []
## {before, cost, back, after}; empty when the raid does not know.
var hq: Dictionary = {}
var lost_upgrade := ""
## What was built and is kept: {kind, piece, corner, street, all}.
var works: Array[Dictionary] = []
## City points that still burn: the site when all was burned.
var embers: PackedVector2Array = []


## The record of the raid `model`, that ended as its last frames say. `middles`: target -> the middle of its house (city metres).
static func of(model: RaidBoardModel, middles: Dictionary) -> RaidOverRecord:
	var out := RaidOverRecord.new()
	var result: Dictionary = {}
	for f: Dictionary in model.frames:
		if not (f["result"] as Dictionary).is_empty():
			result = f["result"]
		if not (f.get("built", {}) as Dictionary).is_empty():
			out.works.append((f["built"] as Dictionary).duplicate(true))
	if result.is_empty():
		return out
	out.holds = result.get("holds", false)
	out.hq = (result.get("hq", {}) as Dictionary).duplicate()
	out.lost_upgrade = result.get("lost_upgrade", "")
	for q: Dictionary in result.get("people", []):
		out.people.append(q.duplicate())
	if out.people.is_empty() and (result["gone"] or result["stayed"]):
		out.people.append({"who": result["who"], "gone": result["gone"]})
	var known := {}
	for q: Dictionary in result.get("places", []):
		known[q["name"]] = q
	var targets: Array = model.data["targets"]
	var fell: Array = model.frames.back()["fell"]
	for i in targets.size():
		var last := i == targets.size() - 1
		var name: String = targets[i]["name"]
		var q: Dictionary = known.get(name, {})
		var burned: bool = q.get("burned", last and result["clean"] and not out.holds)
		var taken: bool = q.get("taken", i < fell.size() and int(fell[i]) > 0 or last and not result["clean"] and not out.holds)
		var at: Vector2 = middles.get(i, model.target_at(i))
		var kind := Mark.NONE
		if last and result["clean"]:
			kind = Mark.LOOP
		elif taken:
			kind = Mark.CROSS
		out.places.append({"id": int(targets[i].get("id", -1)), "name": name, "taken": taken, "burned": burned})
		out.marks.append({"id": int(targets[i].get("id", -1)), "name": name, "at": at, "kind": kind, "half": Vector2.ZERO, "under": at})
		if last and result["clean"] and not out.holds:
			out.embers.append(at)
	return out
