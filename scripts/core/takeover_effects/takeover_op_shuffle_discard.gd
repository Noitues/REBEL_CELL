class_name TakeoverOpShuffleDiscard
extends TakeoverOpHandler
## `shuffle_discard`: the discard pile sorted by card id goes under the draw pile's end (draw + discard), then one
## shuffle of the whole on the fight stream (page RECURSION: only the discard is sorted).

func op_id() -> String:
	return "shuffle_discard"


func apply(_op: Dictionary, x: TakeoverOpContext) -> int:
	var dk: TakeoverDeckState = x.s.deck
	var all: Array = dk.draw + ProtoNum.sort_total(dk.discard, func(c: TakeoverCardState) -> int: return c.id)
	x.s.rng.shuffle(all)
	var np: Array[TakeoverCardState] = []
	np.assign(all)
	dk.draw = np
	dk.discard = []
	return np.size()
