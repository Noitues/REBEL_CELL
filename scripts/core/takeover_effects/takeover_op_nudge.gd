class_name TakeoverOpNudge
extends TakeoverOpHandler
## `nudge`: the spin moves n in the card's direction; with snap_ok the nudge_size rows (LONG NUDGE) set the
## step instead. The nudge_snap rule (SNAP NUDGE) needs the END TURN resolver to find its stop: slice S4.

func op_id() -> String:
	return "nudge"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C))
	if bool(op.get("snap_ok", false)):
		assert(not (TakeoverHooks.has_row(s, x.C, "rule_mod", "nudge_snap") and not s.jam), "SNAP NUDGE needs the END TURN resolver (S4)")
		var size: int = TakeoverHooks.rule_n(s, x.C, "nudge_size")
		if size > 0:
			n = size
	s.nudge += n * x.dir
	return n * x.dir
