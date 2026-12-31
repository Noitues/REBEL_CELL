class_name TakeoverOpNudge
extends TakeoverOpHandler
## `nudge`: the spin moves n in the card's direction; with snap_ok (page nudgeInfo) the nudge_snap rule (SNAP NUDGE,
## not under JAM) moves it to the nearest stop in that direction that arms a type no pointer arms now (else 1), and
## otherwise the nudge_size rows (LONG NUDGE) set the step.

func op_id() -> String:
	return "nudge"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C))
	if bool(op.get("snap_ok", false)):
		if TakeoverHooks.has_row(s, x.C, "rule_mod", "nudge_snap") and not s.jam:
			n = snap_step(s, x.C, x.dir)
		else:
			var size: int = TakeoverHooks.rule_n(s, x.C, "nudge_size")
			if size > 0:
				n = size
	s.nudge += n * x.dir
	return n * x.dir


## SNAP NUDGE's step (page nudgeInfo): the smallest k in 1..N-1 whose spin dir * k arms a type the current spin does
## not, else 1.
static func snap_step(s: TakeoverState, C: TakeoverContent, dir: int) -> int:
	var cur: Array = TakeoverResolver.armed_after(s, C, 0)
	for k in range(1, TakeoverState.N):
		for ty in TakeoverResolver.armed_after(s, C, dir * k):
			if not cur.has(ty):
				return k
	return 1
