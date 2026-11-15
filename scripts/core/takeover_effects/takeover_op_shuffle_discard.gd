class_name TakeoverOpShuffleDiscard
extends TakeoverOpHandler
## `shuffle_discard`: the draw and discard piles together, sorted by card id, one shuffle on the fight stream.

func op_id() -> String:
	return "shuffle_discard"


func apply(_op: Dictionary, x: TakeoverOpContext) -> int:
	var dk: TakeoverDeckState = x.s.deck
	var all: Array = dk.draw + dk.discard
	all = ProtoNum.sort_total(all, func(c: TakeoverCardState) -> int: return c.id)
	x.s.rng.shuffle(all)
	var np: Array[TakeoverCardState] = []
	np.assign(all)
	dk.draw = np
	dk.discard = []
	return np.size()
