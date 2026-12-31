class_name TakeoverOpWheelStatusReset
extends TakeoverOpHandler
## `wheel_status_reset`: the listed wheel statuses go back to their start (a number to 0, a text to "").

func op_id() -> String:
	return "wheel_status_reset"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = 0
	for st in op.get("sts", []):
		if x.s.cs.has(st):
			x.s.cs[st] = "" if x.s.cs[st] is String else 0
			n += 1
	return n
