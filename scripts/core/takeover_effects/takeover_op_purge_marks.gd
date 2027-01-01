class_name TakeoverOpPurgeMarks
extends TakeoverOpHandler
## `purge_marks`: every mark is cleared (and every charge when `charges`).

func op_id() -> String:
	return "purge_marks"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = x.s.marks.size()
	x.s.marks = {}
	if bool(op.get("charges", false)):
		x.s.charges = []
	return n
