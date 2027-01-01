class_name RaidBVerdict
extends RefCounted
## What the campaign makes of a raid that was played (`RaidBFought.take`): it plays the raid again itself from what the player did, closes it and lets the kept
## works stay. A question to what it was given: it changes no campaign, and the same question has the same answer. So it can be asked beside the
## picture as soon as the raid is over (`ahead`), and is there when the player leaves the board. The picture hands over moves here, too, never a result.

const WHY_NO_WAY := "No way leads to us."
const WHY_NOT_OVER := "The raid is not over."
const WHY_AFTER := "This is not said after a raid."
const KEEP := "keep"
const NOTHING := "nothing"

## Why this is no finished raid, or "": then `after` is the campaign after it.
var why: String = ""
## All that is asked, as text: two with the same text have the same answer.
var asked: String = ""
var after: RaidBAftermath = null

var _ground: RaidBGround
var _world: RaidBWorld
var _rules: RaidBData
var _numbers: RaidBAfterData
var _now: RaidBWaiting
var _then: RaidBWaiting
var _moves: Array[Dictionary] = []


## `now`: the raid that waits, with the campaign's stand, which nobody else may have; `then`: the one that follows if nothing else happens.
func _init(ground: RaidBGround, world: RaidBWorld, rules: RaidBData, numbers: RaidBAfterData, now: RaidBWaiting, then: RaidBWaiting, moves: Array[Dictionary]) -> void:
	_ground = ground
	_world = world
	_rules = rules
	_numbers = numbers
	_now = now
	_then = then
	_moves = moves.duplicate(true)
	_rules.prepare()
	asked = var_to_str([RaidBScout._values(_now.stand), _now.kind, _now.hard, _now.is_extra, _then.kind, _then.hard, _moves])


## Works it out. Returns itself.
func judge() -> RaidBVerdict:
	why = _judge()
	return self


func _judge() -> String:
	var next := RaidBNext.new(_ground)
	var order := next.order(_world, _now.stand, _now.kind, _now.hard)
	if order == null:
		return WHY_NO_WAY
	RaidBShop.hand_over(_now.stand, order)
	var raid := RaidB.open(order, _ground, _rules)
	var no := RaidBInput.replay(raid, _moves)
	if no != "":
		return no
	if raid.state.phase != RaidBState.Phase.DONE:
		return WHY_NOT_OVER
	var kept: Array[String] = []
	for move in _moves:
		if move["do"] == KEEP:
			kept.append(move["work"]["kind"])
	RaidBAfter.count(_numbers, raid.state, kept)
	after = RaidBAfter.close(next, _numbers, _now.stand, raid.state, _now.is_extra)
	# with nothing kept and no wreck there is nothing that could stay: then nobody need ask what the raid after this one would be like
	if after.is_over() or kept.is_empty() and after.wrecks.is_empty():
		return ""
	var following := next.order(_world, after.stand, _then.kind, _then.hard)
	return "" if following == null else _keep(RaidBKeep.new(_ground, _numbers, _rules, after, following, 0, raid.state.map))


## What the player let stay, after the raid itself.
func _keep(keep: RaidBKeep) -> String:
	var from := _moves.find_custom(func(q: Dictionary) -> bool: return q["do"] in RaidBInput.AFTER)
	for move in _moves.slice(from) if from >= 0 else ([] as Array[Dictionary]):
		match move["do"]:
			KEEP:
				var no := keep.keep(move["work"])
				if no != "":
					return no
			NOTHING:
				keep.nothing()
			_:
				return WHY_AFTER
	return ""
