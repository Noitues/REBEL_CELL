class_name TakeoverOpStackMul
extends TakeoverOpHandler
## `stack_mul`: multiplies the listed statuses' stacks on each selected segment by `mul`; virus_if: +1 virus on the
## segments that had that status.

func op_id() -> String:
	return "stack_mul"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		var g: TakeoverSegmentState = x.s.segs[i]
		var had: bool = op.has("virus_if") and int(g.st.get(String(op["virus_if"]), 0)) > 0
		for st in op.get("sts", []):
			if int(g.st.get(st, 0)) > 0:
				g.st[st] = int(g.st[st]) * int(op["mul"])
				n += 1
		if had:
			g.virus += 1
	return n
