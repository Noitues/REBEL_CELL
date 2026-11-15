class_name TakeoverOpAim
extends TakeoverOpHandler
## `aim` (plan step LOCK ON / LOCK WAVE): the corp locks a CRUSH on your segment TakeoverPlan.crush_pick chooses, or
## a WAVE on the start TakeoverPlan.wave_pick chooses; it lands at the next END TURN (state flag aim). Nothing to
## lock clears the lock.


func op_id() -> String:
	return "aim"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var aim: Dictionary = {}
	if String(op["kind"]) == TakeoverPlan.AIM_CRUSH:
		var w: int = TakeoverPlan.crush_pick(s)
		if w >= 0:
			aim = {"k": TakeoverPlan.AIM_CRUSH, "i": w, "dir": 0}
	else:
		aim = TakeoverPlan.wave_pick(s)
	if aim.is_empty():
		s.flags.erase("aim")
		return 0
	aim["t"] = s.turn + 1
	s.flags["aim"] = aim
	return 1
