class_name TakeoverOpJunkExhaust
extends TakeoverOpHandler
## `junk_exhaust`: exhausts junk from hand, worst first (n of them, or all); `energy_each` energy per card.
## Result: the number exhausted.

func op_id() -> String:
	return "junk_exhaust"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var all: bool = bool(op.get("all", false))
	var mx: int = s.deck.hand.size() if all else int(TakeoverAmt.value(op.get("n", 1), x, x.C))
	var n: int = 0
	for k in mx:
		if not TakeoverRules.junk_out(s, x.C):
			break
		n += 1
	if op.has("energy_each"):
		s.en += n * int(TakeoverAmt.value(op["energy_each"], x, x.C))
	return n
