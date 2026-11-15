class_name TakeoverOpTurnFlag
extends TakeoverOpHandler
## `turn_flag`: a this-END-TURN switch (blackout, jam, rev, stall), BULWARK (cfg.bulwark x n) or a
## COUNTERMEASURE of n on the target.

func op_id() -> String:
	return "turn_flag"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	match String(op["flag"]):
		"blackout": s.blackout = true
		"jam": s.jam = true
		"rev": s.rev = true
		"stall": s.stall = true
		"bulwark": s.bulwark = s.cfg.bulwark * int(TakeoverAmt.value(op.get("n", 1), x, x.C))
		"countermeasure":
			for i in TakeoverEffects.select(op, x):
				s.cm[i] = int(TakeoverAmt.value(op["n"], x, x.C))
		_: assert(false, "turn flag %s has no rule" % str(op["flag"]))
	return 1
