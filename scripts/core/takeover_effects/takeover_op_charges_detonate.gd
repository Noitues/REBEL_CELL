class_name TakeoverOpChargesDetonate
extends TakeoverOpHandler
## `charges_detonate`: every charge goes off now (the list is emptied first; page fireCharges).

func op_id() -> String:
	return "charges_detonate"


func apply(_op: Dictionary, x: TakeoverOpContext) -> int:
	var L: Array = x.s.charges.duplicate(true)
	x.s.charges = []
	TakeoverHit.fire_charges(x.s, L, x)
	return L.size()
