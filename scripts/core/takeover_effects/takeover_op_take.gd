class_name TakeoverOpTake
extends TakeoverOpHandler
## `take`: each selected corp segment flips to you whatever its integrity (TakeoverHit.flip), + `energy` now.

func op_id() -> String:
	return "take"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		if x.s.segs[i].owner != TakeoverSegmentState.OWNER_CORP:
			continue
		TakeoverHit.flip(x.s, i, x)
		n += 1
		if op.has("energy"):
			x.s.en += int(TakeoverAmt.value(op["energy"], x, x.C))
	return n
