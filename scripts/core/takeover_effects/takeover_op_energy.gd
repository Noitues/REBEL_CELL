class_name TakeoverOpEnergy
extends TakeoverOpHandler
## `energy`: now (+n this turn), next (+n next turn: bonusE), now_or_next (now in the play phase, else next).

func op_id() -> String:
	return "energy"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C)) * x.emp
	var when: String = String(op.get("when", "now"))
	if when == "next" or (when == "now_or_next" and s.ph == "end"):
		s.bonus_e += n
	else:
		s.en += n
	return n
