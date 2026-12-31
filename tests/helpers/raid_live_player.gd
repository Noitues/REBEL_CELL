class_name RaidLivePlayer
extends RefCounted
## A plain player for the lab and the test: it only reads the board's last frame, as a person sees it, and answers with a
## move the board itself would send.

const Phase := RaidBState.Phase
## Pieces it places in one planning.
const PIECES := 3
## Units that make a piece worth setting off.
const ENOUGH := 2


## The next move, or {} when the raid is over; none of those that were `refused`.
static func next(live: RaidLive, refused: Array[Dictionary] = []) -> Dictionary:
	var f: Dictionary = live.model.frames[-1]
	match f["phase"]:
		"crew":
			return _post(live, f)
		"plan":
			return _place(live, f, refused)
		"run":
			for r: Dictionary in f["reaches"]:
				if (r["us"] as Array).size() >= ENOUGH and (r.has("trap") or r.has("feature")):
					return {"do": "spring", "trap": int(r["trap"])} if r.has("trap") else {"do": "spring", "feature": int(r["feature"])}
			return {"do": "go"}
		"stay":
			return {"do": "stay", "yes": false}
	return {}


static func _post(live: RaidLive, f: Dictionary) -> Dictionary:
	var there := (f["posts"] as Array).map(func(q: Array) -> int: return int(q[1]))
	var busy := (f["posts"] as Array).map(func(q: Array) -> String: return q[0])
	var places: Array = live.model.data["places"]
	var order := places.filter(func(p: Dictionary) -> bool: return p.get("must", false)) + places.filter(func(p: Dictionary) -> bool: return not p.get("must", false))
	for p: Dictionary in order:
		if there.has(int(p["site"])):
			continue
		for q: Dictionary in live.model.data["crew"]:
			if not busy.has(q["sign"]):
				return {"do": "post", "sign": q["sign"], "site": int(p["site"])}
	return {}


static func _place(live: RaidLive, f: Dictionary, refused: Array[Dictionary]) -> Dictionary:
	var placed: Dictionary = f["placed"]
	var way: Array = f["routes"][0] if not (f["routes"] as Array).is_empty() else []
	if (placed["traps"] as Array).size() < PIECES:
		for n: float in way:
			for kind: String in f["stock"]["traps"]:
				var move := {"do": "trap", "corner": int(n), "kind": kind}
				if RaidBoardHands.has_trap(f, kind) and RaidBoardHands.trap_corners(f, kind).has(n) and not refused.has(move):
					return move
	if int(f["stock"]["roadblocks"]) > 0 and (placed["roadblocks"] as Array).size() < PIECES:
		var e := _on_their_way(live, f, way)
		if e >= 0:
			return {"do": "wall", "street": e}
	return {"do": "go"}


## The street of `way` nearest to the site that a roadblock may go in, or -1.
static func _on_their_way(live: RaidLive, f: Dictionary, way: Array) -> int:
	for i in range(way.size() - 1, 0, -1):
		for e: float in f["open_streets"]:
			var q: Dictionary = live.model.data["streets"][int(e)]
			if [q["a"], q["b"]] == [way[i], way[i - 1]] or [q["b"], q["a"]] == [way[i], way[i - 1]]:
				return int(e)
	return -1
