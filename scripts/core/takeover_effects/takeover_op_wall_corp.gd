class_name TakeoverOpWallCorp
extends TakeoverOpHandler
## `wall_corp` (plan step WALL, boss variant COMPARTMENTS): the corp raises the WALLs TakeoverPlan.wall_pick chooses
## (the wheel's wall rule; the split rule and its count when the compartments variant is on), for your next turn.


func op_id() -> String:
	return "wall_corp"


func apply(_op: Dictionary, x: TakeoverOpContext) -> int:
	var W: Array = TakeoverPlan.wall_pick(x.s, x.C)
	if not W.is_empty():
		x.s.walls = W
		x.ev.walls_up = W.duplicate()
	return W.size()
