class_name TakeoverOpPower
extends TakeoverOpHandler
## `power`: the POWER `id` is in play (s.powers[id] = 1); its standing rows say what it does.

func op_id() -> String:
	return "power"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	x.s.powers[String(op["id"])] = 1
	return 1
