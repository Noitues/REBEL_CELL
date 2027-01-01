class_name RaidWinner
extends RefCounted
## A good player for films: it plays the raid of an order many times over in the rules alone, each time with another plan and another patience, and
## keeps the moves (RaidBInput) of the best one. The same order and number of tries give the same moves.

const Phase := RaidBState.Phase
## More steps than any raid has.
const STEPS := 400
## Moves of one planning that are looked for before it goes on with what is placed.
const LOOKS := 60

## The best raid: evidence left, and its moves.
var left := 1 << 30
var moves: Array[Dictionary] = []


## Plays `tries` raids of `order`; stops as soon as one has burned it all.
func search(order: RaidBOrder, ground: RaidBGround, rules: RaidBData, tries: int, seed_: int = 1) -> void:
	var dice := RandomNumberGenerator.new()
	for i in tries:
		dice.seed = seed_ * 7919 + i
		var done: Array[Dictionary] = []
		var raid := RaidB.open(order, ground, rules)
		_play(raid, dice, done)
		var lost := raid.state.result != null and raid.state.result.gone
		var now: int = raid.state.evidence + (1000 if lost else 0)
		if now < left:
			left = now
			moves = done
		if left == 0:
			return


static func _play(raid: RaidB, dice: RandomNumberGenerator, done: Array[Dictionary]) -> void:
	var s := raid.state
	var enough := dice.randi_range(1, 4)
	for i in STEPS:
		match s.phase:
			Phase.CREW:
				if not _post(raid, dice, done):
					return
			Phase.PLAN:
				_plan(raid, dice, done)
				if _try(raid, {"do": "start"}, done) != "":
					return
			Phase.RUN:
				for x in raid.ready():
					if x.what != RaidBUse.What.YARD and s.phase == Phase.RUN and raid.affected(x).size() >= enough:
						_try(raid, {"do": "spring", "trap": x.number} if x.what == RaidBUse.What.TRAP else {"do": "spring", "feature": x.number}, done)
				if s.phase == Phase.RUN:
					_try(raid, {"do": "step"}, done)
			Phase.STAY:
				_try(raid, {"do": "stay", "yes": false}, done)
			_:
				return


static func _post(raid: RaidB, dice: RandomNumberGenerator, done: Array[Dictionary]) -> bool:
	var free := raid.state.crew.filter(func(q: RaidBPerson) -> bool: return not raid.state.at.has(q.sign))
	var places := range(raid.state.order.held.size() + 1)
	for i in LOOKS:
		if raid.state.phase != Phase.CREW:
			return true
		if free.is_empty():  # all of them are somewhere, and nobody where they come: somebody has to go there
			free = raid.state.crew.filter(func(q: RaidBPerson) -> bool: return not raid.state.locks.has(q.sign))
		var who: RaidBPerson = free[dice.randi() % free.size()]
		if _try(raid, {"do": "post", "sign": who.sign, "site": places[dice.randi() % places.size()]}, done) == "":
			free.erase(who)
	return raid.state.phase != Phase.CREW


static func _plan(raid: RaidB, dice: RandomNumberGenerator, done: Array[Dictionary]) -> void:
	var s := raid.state
	for i in LOOKS:
		var ways := RaidBPicture._routes(s)
		if ways.is_empty() or (s.hand_blocks <= 0 and s.hand_traps <= 0):
			return
		var way: Array = ways[dice.randi() % ways.size()]
		var k := dice.randi() % maxi(1, way.size() - 1)
		if s.hand_blocks > 0 and dice.randf() < 0.4:
			var e := _street(s.map, int(way[k]), int(way[k + 1])) if way.size() > 1 else -1
			if e >= 0 and not s.blocks.has(e):
				_try(raid, {"do": "wall", "street": e}, done)
		else:
			var n := int(way[k])
			if not s.traps.any(func(t: RaidBTrap) -> bool: return t.corner == n):
				_try(raid, {"do": "trap", "corner": n, "kind": RaidBState.TRAPS[dice.randi() % RaidBState.TRAPS.size()]}, done)


static func _street(map: RaidBMap, a: int, b: int) -> int:
	for i in range(map.first[a], map.first[a + 1]):
		if map.to[i] == b:
			return map.by[i]
	return -1


static func _try(raid: RaidB, move: Dictionary, done: Array[Dictionary]) -> String:
	var q := RaidBInput.act(raid, move)
	var why: String = "unknown" if q.is_empty() else q[1]
	if why == "":
		done.append(move)
	return why
