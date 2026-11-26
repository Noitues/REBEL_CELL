class_name TakeoverOpHeal
extends TakeoverOpHandler
## `heal`: +n integrity on each selected segment (n per segment, x the context's echo multiplier pmul: FOOTHOLD; one that changed side is skipped).

func op_id() -> String:
	return "heal"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var side: String = TakeoverEffects.sel_side(op, x)
	var tot: int = 0
	for i in TakeoverEffects.select(op, x):
		if side != "" and s.segs[i].owner != side:
			continue
		var n: int = int(TakeoverAmt.value(op["n"], x.derive(i), x.C)) * x.pmul * x.emp
		s.segs[i].hp += n
		tot += n
	return tot
