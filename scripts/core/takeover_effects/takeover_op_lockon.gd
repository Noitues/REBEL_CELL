class_name TakeoverOpLockon
extends TakeoverOpHandler
## `lockon`: LOCK ON the selected segments of yours (they fire at END TURN A3.12); skips those already locked.

func op_id() -> String:
	return "lockon"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		if x.s.segs[i].is_ours() and not x.s.lockon.has(i):
			x.s.lockon.append(i)
			n += 1
	return n
