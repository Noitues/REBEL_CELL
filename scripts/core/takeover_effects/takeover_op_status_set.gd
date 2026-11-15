class_name TakeoverOpStatusSet
extends TakeoverOpHandler
## `status_set`: set the stacks of `st` to n on the selected holder (runner, wheel or segments); 0 removes it.

func op_id() -> String:
	return "status_set"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var st: String = String(op["st"])
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C))
	var sel: String = String(op.get("sel", "target"))
	var bags: Array = []
	if sel == "runner":
		bags = [s.rs]
	elif sel == "wheel":
		bags = [s.cs]
	else:
		for i in TakeoverEffects.select(op, x):
			bags.append(s.segs[i].st)
	for b in bags:
		if n <= 0 and not bool(op.get("keep", false)):
			(b as Dictionary).erase(st)
		elif n <= 0:
			b[st] = 0
		else:
			b[st] = n
	return bags.size()
