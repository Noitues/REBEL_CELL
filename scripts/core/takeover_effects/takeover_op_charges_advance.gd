class_name TakeoverOpChargesAdvance
extends TakeoverOpHandler
## `charges_advance`: every charge's countdown drops by n, not below `floor`.

func op_id() -> String:
	return "charges_advance"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C))
	var fl: int = int(op.get("floor", 1))
	for c in x.s.charges:
		c["left"] = maxi(fl, int(c["left"]) - n)
	return x.s.charges.size()
