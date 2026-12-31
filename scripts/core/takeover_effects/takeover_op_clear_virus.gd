class_name TakeoverOpClearVirus
extends TakeoverOpHandler
## `clear_virus`: virus 0 on the selected segments. Result: virus removed.

func op_id() -> String:
	return "clear_virus"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var tot: int = 0
	for i in TakeoverEffects.select(op, x):
		tot += x.s.segs[i].virus
		x.s.segs[i].virus = 0
	return tot
