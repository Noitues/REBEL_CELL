class_name TakeoverEvent
extends RefCounted
## What one action of a Takeover fight did (page `newEv()`): the segments it took and flipped, the ones taken
## during END TURN (`fresh`: they do nothing until the next END TURN), the segments that fired, the hits a
## GUARD blocked, and the act in progress (who is acting: a card, your segment firing, a corp protocol).
## Transient: built per card play (or per END TURN in S4), never saved. S4's forecast trace records into it.

const SIDE_US := "us"
const SIDE_CORP := "corp"

var took: Array[int] = []
var flips: Array[int] = []
var fresh: Array[int] = []
var fired: Array[int] = []
## GUARD blocks: {i, d}.
var gb: Array[Dictionary] = []
## Why the last hit did no damage ("" = it did): GUARD, SEALED, BULWARK, "cut to 0".
var blk: String = ""
## The act in progress: side ("" none, "us", "corp"), segment (-1 = a card), segment type.
var act_side: String = ""
var act_i: int = -1
var act_type: String = ""
## Health the player paid for a unique at play (page ev.uqHp).
var uq_hp: int = 0
## Per-END-TURN once flags of the hooks (page ev.dm and the like): key -> true.
var once: Dictionary = {}
## True while a spike fire runs (page ev.inSpk): it never triggers another spike.
var in_spike: bool = false


## A fresh event with a card act (side us, segment -1).
static func for_card() -> TakeoverEvent:
	var ev := TakeoverEvent.new()
	ev.act_side = SIDE_US
	ev.act_i = -1
	return ev


## True when the act in progress is a card being played.
func is_card_act() -> bool:
	return act_side == SIDE_US and act_i == -1


## Saves the act (to restore after a nested act).
func push_act(side: String, i: int, type: String) -> Array:
	var prev: Array = [act_side, act_i, act_type]
	act_side = side
	act_i = i
	act_type = type
	return prev


## Restores an act saved by push_act.
func pop_act(prev: Array) -> void:
	act_side = prev[0]
	act_i = prev[1]
	act_type = prev[2]
