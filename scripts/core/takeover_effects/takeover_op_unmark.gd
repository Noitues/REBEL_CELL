class_name TakeoverOpUnmark
extends TakeoverOpHandler
## `unmark`: clear the marks on the selected segments (sel corp_marked: every mark).

func op_id() -> String:
	return "unmark"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		if x.s.marks.erase(i):
			n += 1
	return n
