class_name TakeoverOpStatus
extends TakeoverOpHandler
## `status`: `n` stacks of status `st` on each selected segment (page giveSt: LENS / ANTIBODY rows apply), on the
## runner (sel runner) or on the wheel (sel wheel: the wheel's own counter, e.g. ENRAGE). A negative n removes stacks.
## Result: the number of holders it landed on.

func op_id() -> String:
	return "status"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var st: String = String(op["st"])
	var sel: String = String(op.get("sel", "target"))
	if sel == "runner":
		return 1 if TakeoverHit.give_status(s, -1, st, _n(int(TakeoverAmt.value(op["n"], x, x.C)), x), x) else 0
	if sel == "wheel":
		s.cs[st] = int(s.cs.get(st, 0)) + _n(int(TakeoverAmt.value(op["n"], x, x.C)), x)
		return 1
	var side: String = TakeoverEffects.sel_side(op, x)
	var n_ok: int = 0
	for i in TakeoverEffects.select(op, x):
		if side != "" and s.segs[i].owner != side:
			continue
		if TakeoverHit.give_status(s, i, st, _n(int(TakeoverAmt.value(op["n"], x.derive(i), x.C)), x), x):
			n_ok += 1
	return n_ok


## PRP1: the stacks of an empowered fire (positive stacks only; a removal stays as written).
static func _n(n: int, x: TakeoverOpContext) -> int:
	return n * x.emp if n > 0 else n
