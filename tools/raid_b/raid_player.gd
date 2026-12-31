extends RefCounted
## Plays a raid of `campaigns.gd` by the rules alone, about as someone does who looks before they lay: roadblocks where they hold the first longest, traps on
## their way where the rest of the raid, played on in a copy, then burns the most. Nothing is chance.

const Phase := RaidBState.Phase
## Traps laid in one planning at most, how many places are tried for each, and moves after which it gives up.
const TRAPS := 5
const TRIED := 15
const PATIENCE := 2000


## Plays `raid` to its end. Returns all moves.
func play(raid: RaidB) -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	while moves.size() < PATIENCE and raid.state.phase != Phase.DONE:
		if raid.state.phase == Phase.PLAN:
			_walls(raid, moves)
			_traps(raid, moves)
		var move := _next(raid)
		if move.is_empty() or RaidBInput.act(raid, move)[1] != "":
			break
		moves.append(move)
	return moves


func _walls(raid: RaidB, moves: Array[Dictionary]) -> void:
	while RaidBPlacing.left(raid.state) > 0:
		var best := {}
		var most := raid.ahead().value
		for street in RaidBCourse.of(raid.state).streets:
			var move := {"do": "wall", "street": raid.state.map.city_street.find(street)}
			var copy := raid.beside()
			if RaidBInput.act(copy, move)[1] == "" and copy.ahead().value > most:
				most = copy.ahead().value
				best = move
		if best.is_empty() or RaidBInput.act(raid, best)[1] != "":
			return
		moves.append(best)


func _traps(raid: RaidB, moves: Array[Dictionary]) -> void:
	for n in TRAPS:
		var tries: Array[Dictionary] = []
		for corner in RaidBCourse.of(raid.state).corners:
			for kind in RaidBState.TRAPS:
				var move := {"do": "trap", "corner": raid.state.map.city_corner.find(corner), "kind": kind}
				if raid.no_trap(move["corner"], kind) == "" and raid.kit_at(move["corner"], kind) > 0:
					tries.append(move)
		var best := {}
		var most := _worth(raid.beside())
		for i in mini(TRIED, tries.size()):
			var move := tries[(i * tries.size() + n * tries.size() / TRAPS) / mini(TRIED, tries.size()) % tries.size()]
			var copy := raid.beside()
			if RaidBInput.act(copy, move)[1] != "":
				continue
			var worth := _worth(copy)
			if worth > most:
				most = worth
				best = move
		if best.is_empty() or RaidBInput.act(raid, best)[1] != "":
			return
		moves.append(best)


## What is burned when `copy` is played on from here with what lies there, and how long that takes them.
func _worth(copy: RaidB) -> int:
	for i in PATIENCE:
		if copy.state.phase == Phase.DONE:
			break
		var move := _next(copy)
		if move.is_empty() or RaidBInput.act(copy, move)[1] != "":
			break
	return copy.state.steps - copy.state.evidence * PATIENCE


## Posts whoever is asked for; sets off what reaches two of them (or the only one); never stays behind.
func _next(raid: RaidB) -> Dictionary:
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
				if x.what == RaidBUse.What.TRAP and raid.affected(x).size() >= mini(2, s.units.size()):
					return {"do": "spring", "trap": x.number}
			return {"do": "step"}
		Phase.STAY:
			return {"do": "stay", "yes": false}
	return {}
