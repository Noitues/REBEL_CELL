class_name TakeoverOpDisarmType
extends TakeoverOpHandler
## `disarm_type`: the type of each selected segment is disarmed for this END TURN.

func op_id() -> String:
	return "disarm_type"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		x.s.disarm.append(x.s.segs[i].type)
		n += 1
	return n
