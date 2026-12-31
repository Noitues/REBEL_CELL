class_name RaidMoves
extends RefCounted
## What the player did between two frames of a recorded raid, in the board's own words (RaidBoardHands): so a recording can be
## played again by the rules.


## The move that led from frame `was` to `then`; {} when they do not tell.
static func between(was: Dictionary, then: Dictionary) -> Dictionary:
	match then["did"]:
		"post":
			for q: Array in then["posts"]:
				if not (was["posts"] as Array).has(q):
					return {"do": "post", "sign": q[0], "site": int(q[1])}
		"roadblock":
			return {"do": "wall", "street": _new(was["roadblocks"], then["roadblocks"])}
		"taken_back":
			return {"do": "take_back", "street": _new(then["roadblocks"], was["roadblocks"])}
		"moved":
			return {"do": "drive", "from": _new(then["roadblocks"], was["roadblocks"]), "to": _new(was["roadblocks"], then["roadblocks"])}
		"trap":
			for t: Dictionary in then["traps"]:
				if not (was["traps"] as Array).any(func(w: Dictionary) -> bool: return w["corner"] == t["corner"]):
					return {"do": "trap", "corner": int(t["corner"]), "kind": t["kind"]}
		"feature":
			return {"do": "spring", "feature": _new(was["used"], then["used"])}
		"trap_sprung":
			for t: Dictionary in was["traps"]:
				var after := (then["traps"] as Array).filter(func(w: Dictionary) -> bool: return w["corner"] == t["corner"])
				if after.is_empty() or int(after[0]["cool"]) != int(t["cool"]):
					return {"do": "spring", "trap": int(t["corner"])}
		"start", "step":
			return {"do": "step"}
		"stay":
			return {"do": "stay", "yes": (then["result"] as Dictionary).get("stayed", then["phase"] == "run")}
	return {}


## What `then` has that `was` has not (-1: nothing).
static func _new(was: Array, then: Array) -> int:
	for e: float in then:
		if not was.has(e):
			return int(e)
	return -1
