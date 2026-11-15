class_name TakeoverOpMark
extends TakeoverOpHandler
## `mark`: MARK the selected corp segments (page `mark(s, i)`: corp-owned and not sealed). Result: marks placed.


func op_id() -> String:
	return "mark"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		if x.s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and not TakeoverEffects.is_sealed(x.s, i):
			x.s.marks[i] = 1
			n += 1
	return n
