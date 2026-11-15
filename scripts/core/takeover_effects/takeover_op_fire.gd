class_name TakeoverOpFire
extends TakeoverOpHandler
## `fire`: each selected segment of yours fires for you (E2), `times` each (index order) or the list `times` rounds
## (round_robin); the list is taken first and ownership re-checked before every fire; `spike` = a spike fire.

func op_id() -> String:
	return "fire"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var list: Array = TakeoverEffects.select(op, x)
	var times: int = int(TakeoverAmt.value(op.get("times", 1), x, x.C))
	var spike: bool = bool(op.get("spike", false))
	var n: int = 0
	var seq: Array = []
	if String(op.get("order", "index")) == "round_robin":
		for r in times:
			seq.append_array(list)
	else:
		for i in list:
			for r in times:
				seq.append(i)
	for i in seq:
		if not s.segs[i].is_ours():
			continue
		if spike:
			TakeoverHit.spike_fire(s, i, x)
		else:
			TakeoverHit.fire(s, i, x)
		n += 1
	return n
