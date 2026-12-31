class_name TakeoverOpRunnerHeal
extends TakeoverOpHandler
## `runner_heal`: runner health + n x cardHeal, capped at the maximum (only when cardHeal > 0).

func op_id() -> String:
	return "runner_heal"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	if s.cfg.card_heal <= 0:
		return 0
	var h0: int = s.rhp
	s.rhp = mini(s.rhp_max, s.rhp + int(TakeoverAmt.value(op["n"], x, x.C)) * s.cfg.card_heal)
	return s.rhp - h0
