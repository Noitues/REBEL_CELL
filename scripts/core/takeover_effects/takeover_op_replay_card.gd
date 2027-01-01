class_name TakeoverOpReplayCard
extends TakeoverOpHandler
## `replay_card`: the card just played happens again, free (TakeoverSession.replay: TWIN `times` in a row while
## its corp target stands; U_TWICE once more a turn up to max_turn). As a standing row it is read by card play.

func op_id() -> String:
	return "replay_card"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	if x.card == null:
		return 0
	TakeoverSession.make(x.s, x.C).replay(x.card, x, op)
	return 1
