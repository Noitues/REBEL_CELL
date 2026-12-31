class_name RaidLiveAfter
extends RefCounted
## What follows a live raid while its board still stands: what it changes in the campaign (RaidBAfter), for the report, and which of
## its plays may stay for good (RaidBKeep), as the board's frames "keep" and "kept". It works out no rule. The campaign after it is in
## `aftermath`; the one it was given is as it was.

const NUMBERS: RaidBAfterData = preload("res://content/config/raid_b_after.tres")
## The rules' names of what made a play, where the board has others.
const PIECES: Dictionary[String, String] = {"BOX": "YARD", "WALL": "BLOCK"}

## The campaign after the raid; null until it is over.
var aftermath: RaidBAftermath

var _next: RaidBNext
var _stand: RaidBStand
var _extra := false
## func(stand: RaidBStand) -> Array: [kind, hard] of the raid that would follow.
var _comes: Callable
var _aside := RaidBAside.new()
var _keep: RaidBKeep
var _looks := false
## What the board shows of the offers: those whose place lies in this raid's streets.
var _shown: Array[RaidBOffer] = []


## `stand`: the campaign before the raid; `extra`: it came on top of those the Heat bar draws.
func _init(ground: RaidBGround, stand: RaidBStand, comes: Callable, extra: bool = false) -> void:
	_next = RaidBNext.new(ground)
	_stand = stand
	_comes = comes
	_extra = extra


## The raid `s` is over: what the report says besides its own result. Which plays may stay is worked out meanwhile.
func close(s: RaidBState) -> Dictionary:
	aftermath = RaidBAfter.close(_next, NUMBERS, _stand, s, _extra)
	if not aftermath.is_over():
		_looks = true
		var next := _next
		var after := aftermath
		var comes: Array = _comes.call(after.stand.copy())
		var w := s.order.world
		_aside.ask(func() -> RaidBKeep:
			var order := next.order(w, after.stand, comes[0], comes[1])
			return null if order == null else RaidBKeep.new(next.ground, NUMBERS, s.rules, after, order, 0, s.map))
	return _facts(s)


## Whether it is known which plays may stay.
func is_ready() -> bool:
	if _looks:
		var a := _aside.take()
		if a != null:
			_keep = a.value
			_looks = false
	return not _looks


## The plays that may stay now, in the board's words; empty: this is over.
func offers(s: RaidBState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_shown = []
	for o in _keep.offers if _keep != null else ([] as Array[RaidBOffer]):
		var q := _play(s.map, o.at, PIECES.get(o.play.piece, o.play.piece))
		if not (q["all"] as Array).is_empty():
			_shown.append(o)
			out.append(q)
	return out


## The number in the last `offers` of the play the rules know as `work`, -1: none of them.
func find(work: Dictionary) -> int:
	return _shown.find_custom(func(o: RaidBOffer) -> bool: return o.at == work)


## Lets play `i` of `offers` stay. Returns what was built in the board's words, with the rules' own in `work`, or why not ({"why"}).
func keep(s: RaidBState, i: int) -> Dictionary:
	var o := _shown[i]
	var built := _play(s.map, o.at, PIECES.get(o.play.piece, o.play.piece))
	var no := _keep.keep(o.at)
	built["work"] = o.at
	return built if no == "" else {"why": no}


## No more of them stays.
func nothing() -> void:
	if _keep != null:
		_keep.nothing()


## {piece, kind, corner, street, all: [[street or corner, the corner a ONE WAY cannot be walked from, or -1]]}, in this raid's numbers.
func _play(m: RaidBMap, at: Dictionary, piece: String) -> Dictionary:
	var kind: String = at["kind"]
	var corner := m.city_corner.find(int(at.get("n", -1)))
	var street := m.city_street.find(int(at.get("e", -1)))
	var all: Array = []
	if corner >= 0 or street >= 0:
		if kind == "RUBBLE":
			for e in m.ends.size():
				if m.ends[e].x == corner or m.ends[e].y == corner:
					all.append([e, -1])
		else:
			for x: Variant in _keep.build.whole(at).get("all", [at.get("n", at.get("e"))]):
				var one: Array = [m.city_street.find(int(x[0])), m.city_corner.find(int(x[1]))] if x is Array else [(m.city_corner if kind == "GRID" else m.city_street).find(int(x)), -1]
				if one[0] >= 0 and (kind != "ONEWAY" or one[1] >= 0):
					all.append(one)
	return {"piece": piece, "kind": kind, "corner": corner, "street": street, "all": all}


## Whether our HQ was what they came for, in the last raid or in any other, and stands with `hq` left. Then it is hurt or whole, never fallen.
static func holds(order: RaidBOrder, hq: int) -> bool:
	return hq > 0 and (order.streets.last or order.streets.target == order.world.home)


func _facts(s: RaidBState) -> Dictionary:
	var then := aftermath.stand
	var w := s.order.world
	var places: Array = []
	for p in s.posts:
		var fell := s.goals.filter(func(g: RaidBGoal) -> bool: return g.district == p.district and g.fell > 0)
		places.append({"name": RaidBNames.site(s.rules, w, p.district), "taken": aftermath.is_over() if p.district == w.home else not then.held.has(p.district),
			"burned": then.open.has(p.district), "fell_step": null if fell.is_empty() else fell[0].fell})
	var people: Array = []
	for sign in aftermath.people:
		people.append({"who": sign, "gone": not s.stayed.any(func(x: RaidBLeft) -> bool: return x.sign == sign)})
	var combos: Array[Dictionary] = []
	for t in RaidBTally.of(s.rules, s.combos):
		combos.append({"word": t.combo.title, "times": t.times})
	return {"combos": combos, "hq": {"before": _stand.hq, "cost": s.result.cost, "back": s.result.back, "after": then.hq}, "lost_upgrade": aftermath.upgrade,
		"places": places, "holds": holds(s.order, then.hq), "people": people}
