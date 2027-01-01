class_name RaidBPlayer
extends RefCounted
## Plays a raid by its rules alone, without a board, and writes down what it did as `RaidBInput` takes it: posts whoever is asked for, lays traps on their way,
## sets off what reaches somebody, never stays behind.

const Phase := RaidBState.Phase
## Traps it lays in one planning, and moves after which it gives up.
const TRAPS := 3
const PATIENCE := 2000


## Plays `raid` to its end. Returns all moves.
static func play(raid: RaidB) -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	for i in PATIENCE:
		if raid.state.phase == Phase.DONE:
			break
		var laid := 0
		if raid.state.phase == Phase.PLAN:
			for q in _traps(raid):
				if laid < TRAPS and RaidBInput.act(raid, q)[1] == "":
					moves.append(q)
					laid += 1
		var move := _next(raid)
		if move.is_empty() or RaidBInput.act(raid, move)[1] != "":
			break
		moves.append(move)
	return moves


static func _next(raid: RaidB) -> Dictionary:
	var s := raid.state
	match s.phase:
		Phase.CREW:
			var ours := [s.order.world.home] + Array(s.order.held)
			for must: bool in [true, false]:
				for p in s.posts:
					for q in s.crew:
						if p.must == must and not s.at.has(q.sign) and not s.at.values().has(p.district):
							return {"do": "post", "site": ours.find(p.district), "sign": q.sign}
		Phase.PLAN:
			return {"do": "start"}
		Phase.RUN:
			for x in raid.ready():
				if x.what == RaidBUse.What.TRAP and not raid.affected(x).is_empty():
					return {"do": "spring", "trap": x.number}
			return {"do": "step"}
		Phase.STAY:
			return {"do": "stay", "yes": false}
	return {}


static func _traps(raid: RaidB) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in RaidBCourse.of(raid.state).corners:
		for kind in RaidBState.TRAPS:
			out.append({"do": "trap", "corner": raid.state.map.city_corner.find(n), "kind": kind})
	return out
