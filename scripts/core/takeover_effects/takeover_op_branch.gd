class_name TakeoverOpBranch
extends TakeoverOpHandler
## `branch`: runs `then` when the condition holds, else `else`; with `sel`: once per selected segment (selector "it"
## inside), each re-checked to be the corp's; no `if` = always. Result: the last list's result.

func op_id() -> String:
	return "branch"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	if not op.has("sel"):
		TakeoverEffects.run(x.s, op.get("then", []) if TakeoverEffects.cond(op["if"], x) else op.get("else", []), x)
		return x.prev
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		if x.s.segs[i].owner != TakeoverSegmentState.OWNER_CORP:
			continue
		var y: TakeoverOpContext = x.derive(i)
		TakeoverEffects.run(x.s, op.get("then", []) if TakeoverEffects.cond(op.get("if", "always"), y) else op.get("else", []), y)
		n += 1
	return n
