class_name TakeoverOpMarkSpread
extends TakeoverOpHandler
## `mark_spread`: each mark held (index order, list taken first) marks its unmarked corp neighbors its effect reaches.

func op_id() -> String:
	return "mark_spread"


func apply(_op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var L: Array = s.marks.keys()
	IdSort.sort_ids(L)
	var n: int = 0
	for i in L:
		for j in TakeoverRules.nbx(s, int(i), "p"):
			if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP and not s.marks.has(j) and not TakeoverEffects.is_sealed(s, j):
				s.marks[j] = 1
				n += 1
	return n
