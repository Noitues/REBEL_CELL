class_name TakeoverOpSealCorp
extends TakeoverOpHandler
## `seal_corp` (plan step SEAL): the corp seals the segments TakeoverPlan.seal_pick chooses for your next turn.


func op_id() -> String:
	return "seal_corp"


func apply(_op: Dictionary, x: TakeoverOpContext) -> int:
	var S: Array = TakeoverPlan.seal_pick(x.s, x.C)
	if not S.is_empty():
		TakeoverPlan.seal_set(x.s, S)
		x.ev.seals_up = S.duplicate()
	return S.size()
