class_name TakeoverOpGuard
extends TakeoverOpHandler
## `guard`: GUARD hits on each selected segment of yours (add or set); imp_bonus adds the guard_extra rows
## (BLASTDOORS).

func op_id() -> String:
	return "guard"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C))
	if bool(op.get("imp_bonus", false)):
		n += TakeoverHooks.rule_n(s, x.C, "guard_extra")
	var k: int = 0
	for i in TakeoverEffects.select(op, x):
		if not s.segs[i].is_ours():
			continue
		s.guard[i] = n if String(op.get("mode", "add")) == "set" else int(s.guard.get(i, 0)) + n
		k += 1
	return k
